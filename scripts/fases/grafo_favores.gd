class_name GrafoFavores
extends RefCounted
## [N2] Grafo de favores da fase 1982 (data/fases/favores_1982.json, Narrativa N4.4).
##
## Dois grafos:
## 1. Mapa: os trechos (escola, obra, estrada, rua, comércio) ligados por caminhadas com custo
##    em tempo. Dijkstra dá a distância mínima entre dois trechos.
## 2. Estados do dia: (onde o Catalisador está, quais favores já fez). Ir a um estranho custa
##    caminhada + 1 de conversa bem feita + o custo do favor. Dijkstra sobre esses estados acha a
##    rota mais rápida até juntar `meta_itens` itens da escola. Isso mostra que a fase é possível
##    dentro das 24 unidades e serve de referência para o teste.
## Os dois Dijkstra usam a mesma fila de prioridade (min-heap) escrita à mão, como no I5.

const CAMINHO: String = "res://data/fases/favores_1982.json"
const CUSTO_CONVERSA: int = 1

var dados: Dictionary = {}
var trechos: Array = []
var ids: Array = []          # ordem fixa dos estranhos (bit i da máscara = estranho i)
var _dist: Dictionary = {}   # trecho -> {trecho -> custo}


static func carregar(caminho: String = CAMINHO) -> GrafoFavores:
	var g := GrafoFavores.new()
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if typeof(d) != TYPE_DICTIONARY:
		push_error("Grafo de favores inválido em " + caminho)
		return g
	g.dados = d
	g.trechos = (d["trechos"] as Dictionary).keys()
	g.ids = (d["estranhos"] as Dictionary).keys()
	for t in g.trechos:
		g._dist[t] = g._dijkstra_mapa(t)
	return g


func estranho(id: String) -> Dictionary:
	return dados.get("estranhos", {}).get(id, {})


func nome_item(item: String) -> String:
	return str(dados.get("itens", {}).get(item, {}).get("nome", item))


func e_da_escola(item: String) -> bool:
	return bool(dados.get("itens", {}).get(item, {}).get("escola", false))


func itens_escola() -> Array:
	var lista := []
	for item in dados.get("itens", {}):
		if e_da_escola(item):
			lista.append(item)
	return lista


## Distância mínima (tempo de caminhada) entre dois trechos.
func distancia(de: String, para: String) -> int:
	return int(_dist.get(de, {}).get(para, 999))


## O estranho já pode ser procurado? (os de "depois_de" precisam ter sido convencidos antes)
func disponivel(id: String, convencidos: Array) -> bool:
	for antes in estranho(id).get("depois_de", []):
		if not antes in convencidos:
			return false
	return true


## Quem já pode ser procurado e ainda não fez o favor.
func disponiveis(convencidos: Array, feitos: Array) -> Array:
	var lista := []
	for id in ids:
		if not id in feitos and disponivel(id, convencidos):
			lista.append(id)
	return lista


## Rota mais rápida até juntar `meta` itens da escola, saindo de `inicio`.
## mascara_inicial: favores já feitos (ver mascara_de), para calcular a partir de um ponto
## de retorno no meio do dia. Devolve {"custo": int, "rota": Array[String] com os estranhos
## na ordem, "itens": Array}. custo = -1 se não houver rota.
func rota_mais_rapida(meta: int = -1, mascara_inicial: int = 0) -> Dictionary:
	if meta < 0:
		meta = int(dados.get("meta_itens", 4))
	var inicio: String = dados.get("inicio", "escola")
	var n := ids.size()
	var melhor := {}     # chave "trecho|mascara" -> custo
	var anterior := {}   # chave -> [chave anterior, estranho]
	var heap: Array = []
	var chave0 := "%s|%d" % [inicio, mascara_inicial]
	melhor[chave0] = 0
	_empurrar(heap, [0, inicio, mascara_inicial])
	while not heap.is_empty():
		var topo: Array = _tirar(heap)
		var custo: int = topo[0]
		var local: String = topo[1]
		var mascara: int = topo[2]
		var chave := "%s|%d" % [local, mascara]
		if custo > int(melhor.get(chave, 1 << 30)):
			continue
		var mochila := _mochila(mascara)
		if _conta_escola(mochila) >= meta:
			return {"custo": custo, "rota": _refazer(anterior, chave), "itens": mochila}
		var feitos := _ids_da_mascara(mascara)
		for i in n:
			if mascara & (1 << i):
				continue
			var id: String = ids[i]
			var e := estranho(id)
			if not disponivel(id, feitos):
				continue
			var pede: String = e.get("pede", "")
			if pede != "" and not pede in mochila:
				continue
			var trecho: String = e["trecho"]
			var novo_custo := custo + distancia(local, trecho) + CUSTO_CONVERSA + int(e.get("custo_favor", 0))
			var nova_chave := "%s|%d" % [trecho, mascara | (1 << i)]
			if novo_custo < int(melhor.get(nova_chave, 1 << 30)):
				melhor[nova_chave] = novo_custo
				anterior[nova_chave] = [chave, id]
				_empurrar(heap, [novo_custo, trecho, mascara | (1 << i)])
	return {"custo": -1, "rota": [], "itens": []}


## Máscara de bits dos estranhos que já fizeram o favor.
func mascara_de(feitos: Array) -> int:
	var mascara := 0
	for i in ids.size():
		if ids[i] in feitos:
			mascara |= 1 << i
	return mascara


# ---------- internos ----------

func _dijkstra_mapa(origem: String) -> Dictionary:
	var dist := {origem: 0}
	var heap: Array = []
	_empurrar(heap, [0, origem])
	while not heap.is_empty():
		var topo: Array = _tirar(heap)
		var d: int = topo[0]
		var t: String = topo[1]
		if d > int(dist.get(t, 1 << 30)):
			continue
		for lig in dados.get("ligacoes", []):
			var vizinho := ""
			if lig[0] == t:
				vizinho = lig[1]
			elif lig[1] == t:
				vizinho = lig[0]
			else:
				continue
			var nd := d + int(lig[2])
			if nd < int(dist.get(vizinho, 1 << 30)):
				dist[vizinho] = nd
				_empurrar(heap, [nd, vizinho])
	return dist


## Itens na mão depois de fazer os favores da máscara (o que foi pedido sai, o que foi dado entra).
func _mochila(mascara: int) -> Array:
	var itens := []
	for i in ids.size():
		if mascara & (1 << i):
			for item in estranho(ids[i]).get("entrega", []):
				itens.append(item)
	for i in ids.size():
		if mascara & (1 << i):
			itens.erase(estranho(ids[i]).get("pede", ""))
	return itens


func _conta_escola(itens: Array) -> int:
	var total := 0
	for item in itens:
		if e_da_escola(item):
			total += 1
	return total


func _ids_da_mascara(mascara: int) -> Array:
	var lista := []
	for i in ids.size():
		if mascara & (1 << i):
			lista.append(ids[i])
	return lista


func _refazer(anterior: Dictionary, chave: String) -> Array:
	var rota := []
	while anterior.has(chave):
		rota.push_front(anterior[chave][1])
		chave = anterior[chave][0]
	return rota


# min-heap de Arrays comparados pelo primeiro elemento (custo)
func _empurrar(heap: Array, item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var pai := (i - 1) / 2
		if heap[pai][0] <= heap[i][0]:
			break
		var tmp: Array = heap[pai]
		heap[pai] = heap[i]
		heap[i] = tmp
		i = pai


func _tirar(heap: Array) -> Array:
	var topo: Array = heap[0]
	var ultimo: Array = heap.pop_back()
	if not heap.is_empty():
		heap[0] = ultimo
		var i := 0
		var n := heap.size()
		while true:
			var e := 2 * i + 1
			var d := 2 * i + 2
			var m := i
			if e < n and heap[e][0] < heap[m][0]:
				m = e
			if d < n and heap[d][0] < heap[m][0]:
				m = d
			if m == i:
				break
			var tmp: Array = heap[m]
			heap[m] = heap[i]
			heap[i] = tmp
			i = m
	return topo
