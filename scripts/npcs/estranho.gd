class_name Estranho
extends Morador
## [N4/N5/N6] Estranho da fase 1982 (Narrativa N4.3 e N4.4). Mapa livre, sem ordem fixa.
## - Ainda bloqueado no grafo de favores: "Agora não posso." sem gastar tempo.
## - Primeira vez: conversa (DialogoManager). Gasta o maior `tempo` das respostas escolhidas.
##   Convenceu (sem falha e nota >= 70) → passa para o favor. Autoridade fecha a porta:
##   gasta tempo e dá para tentar de novo mais tarde.
## - Favor: se o Catalisador tem o item que ele pede (ou ele não pede nada), troca na hora:
##   o item pedido sai de GameState.itens_troca e os itens dados entram em itens_troca ou
##   itens_escola. O custo_favor (ex.: carregar tijolos) também gasta tempo.
## Quem desconta o tempo é a fase, pelo sinal gastou_tempo.

signal gastou_tempo(quantidade: int)
signal favor_feito(id: String)

const NAO_CONVENCIDO: int = 0
const CONVENCIDO: int = 1
const FEITO: int = 2

## Grafo de favores da fase (a fase entrega no _ready dela).
var grafo: GrafoFavores


func situacao() -> int:
	return int(GameState.estranhos_1982.get(morador_id, NAO_CONVENCIDO))


func e_a_vez() -> bool:
	if grafo == null or situacao() == FEITO:
		return false
	return grafo.disponivel(morador_id, convencidos())


func ja_concluido() -> bool:
	return situacao() == FEITO


static func convencidos() -> Array:
	var lista := []
	for id in GameState.estranhos_1982:
		if int(GameState.estranhos_1982[id]) >= CONVENCIDO:
			lista.append(id)
	return lista


func interagir(jogador: Player) -> void:
	if _conversando:
		return
	_conversando = true
	jogador.pode_mover = false

	if situacao() == FEITO:
		await _mostrar(["Já fiz a minha parte. Boa sorte com a escola!"], nome_de(morador_id))
	elif not grafo.disponivel(morador_id, convencidos()):
		await _mostrar(["Agora não posso, estou ocupado."], nome_de(morador_id))
		await _eco(["Talvez alguém por aqui conheça essa pessoa e possa apresentar você."])
	else:
		if situacao() == NAO_CONVENCIDO:
			await _conversar_1982()
		if situacao() == CONVENCIDO:
			await _tentar_favor()

	get_tree().call_group("moradores", "atualizar_indicador")
	_conversando = false
	if is_instance_valid(jogador):
		jogador.pode_mover = true


func _conversar_1982() -> void:
	if not ResourceLoader.exists(dialogo):
		print("Ainda não existe: ", dialogo)
		return
	var resultado: Dictionary = await DialogoManager.iniciar(dialogo)
	gastou_tempo.emit(maxi(1, int(resultado.get("tempo", 1))))
	if resultado.get("falhou", false):
		Audio.tocar_efeito("tensao")
		await _mostrar(["Assim não! Pode ir embora."], nome_de(morador_id))
		await _eco(["Ele fechou a porta. Estranhos não devem nada a ninguém: mandar não funciona.", "Dá para tentar de novo, mas vai custar mais tempo."])
		return
	if not _convenceu(resultado):
		Audio.tocar_efeito("erro")
		var d := DialogoLoader.carregar(dialogo)
		await _mostrar(["Hum... não sei, não. Volte outra hora."], nome_de(morador_id))
		await _eco([d.dica if d and d.dica != "" else "Tente de outro jeito."])
		return
	GameState.estranhos_1982[morador_id] = CONVENCIDO
	Audio.tocar_efeito("acerto")


func _convenceu(resultado: Dictionary) -> bool:
	var d := DialogoLoader.carregar(dialogo)
	if d == null:
		return false
	var analise := ValidadorGrafo.analisar(d)
	if not analise["ok"]:
		return false
	var nota := ValidadorGrafo.nota(int(resultado["pontos"]), analise["s_min"], analise["s_max"])
	print("[%s] S=%d nota=%.1f tempo=%d" % [morador_id, resultado["pontos"], nota, resultado.get("tempo", 0)])
	return nota >= AvaliadorConversa.NOTA_MINIMA


func _tentar_favor() -> void:
	var e := grafo.estranho(morador_id)
	var pede: String = e.get("pede", "")
	if pede != "" and not pede in GameState.itens_troca:
		await _mostrar([str(e.get("fala_pede", "Preciso de uma coisa antes."))], nome_de(morador_id))
		return
	if pede != "":
		GameState.itens_troca.erase(pede)
	if int(e.get("custo_favor", 0)) > 0:
		gastou_tempo.emit(int(e["custo_favor"]))
	await _mostrar([str(e.get("fala_entrega", "Aqui está."))], nome_de(morador_id))
	var recebidos: Array[String] = []
	for item in e.get("entrega", []):
		if grafo.e_da_escola(item):
			if not item in GameState.itens_escola:
				GameState.itens_escola.append(item)
				Audio.tocar_efeito("item")
		elif not item in GameState.itens_troca:
			GameState.itens_troca.append(item)
		recebidos.append("Você recebeu: %s." % grafo.nome_item(item))
	GameState.estranhos_1982[morador_id] = FEITO
	await _eco(recebidos)
	favor_feito.emit(morador_id)
