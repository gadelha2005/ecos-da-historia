extends Node
## Teste dos cards N1 a N10: joga a fase 1982 montada, sozinho.
## Confere o grafo de favores (N2: Dijkstra acha 4 itens dentro de 24), entra pelo portal
## dourado do hub, fala com o Professor, testa estranho bloqueado (não gasta tempo), caminhada
## entre trechos e Autoridade (gasta tempo, porta fecha), o relógio desligado (não reinicia),
## o relógio estourando com menos de 4 itens (N4.R reinicia), e depois faz a rota do Dijkstra,
## abre a escola (N9) e volta ao hub com a Chave da Educação (4 zonas com cor).
## Roda com --headless (fecha sozinho e imprime APROVADO/REPROVADO).

const CENA_FASE: String = "res://scenes/fases/fase_1982.tscn"
const CENA_HUB: String = "res://scenes/hub/hub.tscn"
const LIMITE_SEGUNDOS: float = 240.0

var _pesos: Dictionary = {}
var _tempo: float = 0.0
var _ok: bool = true
var _autoritario: bool = false


func _ready() -> void:
	if get_tree().current_scene == self:
		set_process(false)
		var executor: Node = (get_script() as GDScript).new()
		executor.name = "ExecutorN10"
		get_tree().root.add_child.call_deferred(executor)
		return
	_rodar.call_deferred()


func _process(delta: float) -> void:
	_tempo += delta
	if Mensagem.esta_aberta():
		Mensagem._avancar.emit()
	for no in get_tree().root.get_children():
		if no is CardSaber:
			no.fechar()
	if _tempo > LIMITE_SEGUNDOS:
		_fim(false, "tempo esgotado")


func _rodar() -> void:
	var grafo := GrafoFavores.carregar()
	var rota := grafo.rota_mais_rapida(4)
	print("  rota mais rápida (Dijkstra): ", rota)
	_checar(rota["custo"] > 0 and rota["custo"] <= 24, "N2: 4 itens possíveis em %d de 24" % rota["custo"])
	_checar(grafo.disponiveis([], []) == ["motorista", "vendedora", "pedreiro"], "N2: três pontos de partida")
	_checar(not grafo.disponivel("vigia", ["motorista"]) and grafo.disponivel("vigia", ["motorista", "dono_venda"]), "N2: vigia só depois do dono da venda")

	GameState.reiniciar()
	GameState.nome_jogador = "Teste"
	GameState.intro_vista = true
	GameState.moradores_concluidos = GameState.MORADORES.size()
	for f in [GameState.FASE_1904, GameState.FASE_1973, GameState.FASE_1979]:
		GameState.dar_chave(f)
		GameState.encaixar_chave(f)
	DialogoManager.mostrar_fala = func(_t: String) -> void: pass
	DialogoManager.escolher = _escolher

	SceneManager.trocar_cena(CENA_HUB, "Spawn_Portal1979")
	await _esperar_cena(CENA_HUB)
	await get_tree().create_timer(0.5).timeout
	var portal: Portal = get_tree().current_scene.get_node("Portais/Portal1982")
	_checar(portal.cena_destino == CENA_FASE, "portal dourado aponta para fase_1982.tscn")
	_checar(GameState.portal_liberado(GameState.FASE_1982), "portal de 1982 liberado")

	SceneManager.trocar_cena(CENA_FASE, "Spawn_Inicio")
	await _esperar_cena(CENA_FASE)
	await get_tree().create_timer(0.5).timeout
	var fase := get_tree().current_scene
	_checar(get_tree().get_nodes_in_group("moradores").size() == 9, "Professor + 8 estranhos na fase")
	_checar(fase.trecho_atual == "escola", "começa no trecho da escola")
	var arte: Morador = fase.get_node("Moradores/Estranho_menina")
	_checar(arte.sprite.sprite_frames.resource_path.ends_with("fase1982/morador_menina.tres"), "arte de 1982 carregada (N7)")

	await _falar(fase, fase.professor)
	_checar(fase.professor.apresentou, "Professor explicou o material perdido")

	# N6: estranho bloqueado não abre conversa nem gasta tempo
	await _falar(fase, fase.get_node("Moradores/Estranho_vigia"))
	_checar(GameState.tempo_restante == 24, "vigia bloqueado: \"Agora não posso\" sem gastar tempo")

	# N3: andar até outro trecho gasta 1
	fase._on_trecho(fase.jogador, "estrada")
	_checar(GameState.tempo_restante == 23, "caminhar até a estrada gastou 1")

	# Autoridade: o motorista fecha a porta, gasta tempo e continua não convencido
	_autoritario = true
	await _falar(fase, fase.get_node("Moradores/Estranho_motorista"))
	_autoritario = false
	_checar(GameState.tempo_restante == 21 and int(GameState.estranhos_1982.get("motorista", 0)) == 0, "autoridade fechou a porta e gastou 2")

	# relógio desligado: o dia não acaba
	Config.relogio_ligado = false
	fase.gastar(30)
	await get_tree().create_timer(0.6).timeout
	_checar(get_tree().current_scene == fase, "relógio desligado: a fase não reinicia por tempo")
	Config.relogio_ligado = true
	GameState.tempo_restante = 21
	fase.relogio.atualizar()

	# N4.R: o dia acaba com menos de 4 itens → reinicia
	fase.gastar(30)
	await _esperar_reinicio(fase)
	fase = get_tree().current_scene
	_checar(GameState.tentativas[GameState.FASE_1982] == 1, "relógio estourou e a fase reiniciou")
	_checar(GameState.tempo_restante == 24 and GameState.estranhos_1982.is_empty(), "dia recomeçou do zero")

	# rota do Dijkstra, jogando
	await _falar(fase, fase.professor)
	for id in rota["rota"]:
		var e: Estranho = fase.get_node("Moradores/Estranho_%s" % id)
		fase._on_trecho(fase.jogador, grafo.estranho(id)["trecho"])
		await _falar(fase, e)
		_checar(e.ja_concluido(), "%s fez o favor" % Morador.nome_de(id))
	print("  itens da escola: ", GameState.itens_escola, " tempo restante: ", GameState.tempo_restante)
	_checar(GameState.itens_escola.size() >= 4, "4 itens da escola juntos")
	_checar(GameState.tempo_restante == 24 - int(rota["custo"]), "jogando a rota gastou o mesmo tempo do Dijkstra (%d)" % rota["custo"])

	fase._on_trecho(fase.jogador, "escola")
	fase.jogador.pode_mover = true
	fase.professor.interagir(fase.jogador)
	await _esperar_cena(CENA_HUB)
	_checar(GameState.tem_chave(GameState.FASE_1982), "Chave da Educação recebida")
	var limite := _tempo + 15.0
	while not GameState.chaves_encaixadas[GameState.FASE_1982] and _tempo < limite:
		await get_tree().process_frame
	_checar(GameState.cor_zona(GameState.FASE_1982) == 1.0, "última chave encaixada e zona da educação com cor")
	_checar(GameState.total_chaves() == 4, "as 4 chaves estão com o Catalisador")
	_fim(_ok, "")


func _falar(fase: Node, quem: Morador) -> void:
	_guardar_pesos(quem.dialogo)
	fase.jogador.pode_mover = true
	await quem.interagir(fase.jogador)
	await get_tree().create_timer(0.1).timeout


func _escolher(pergunta: String, opcoes: Array[Dictionary]) -> int:
	if _autoritario:
		for i in opcoes.size():
			if opcoes[i]["tipo"] == "autoridade":
				return i
	return _escolher_melhor(pergunta, opcoes)


func _esperar_reinicio(antiga: Node) -> void:
	while get_tree().current_scene == antiga or get_tree().current_scene == null \
			or get_tree().current_scene.scene_file_path != CENA_FASE:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout


func _esperar_cena(caminho: String) -> void:
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != caminho:
		await get_tree().process_frame


func _escolher_melhor(_pergunta: String, opcoes: Array[Dictionary]) -> int:
	var melhor := -1
	for i in opcoes.size():
		if not opcoes[i]["habilitada"]:
			continue
		if melhor == -1 or _pesos.get(opcoes[i]["texto"], 0) > _pesos.get(opcoes[melhor]["texto"], 0):
			melhor = i
	return melhor


func _guardar_pesos(caminho: String) -> void:
	_pesos.clear()
	if caminho == "" or not ResourceLoader.exists(caminho):
		return
	var d := DialogoLoader.carregar(caminho)
	for no_id in d.nos:
		for op in d.nos[no_id].opcoes:
			_pesos[op.texto] = op.peso


func _checar(cond: bool, descricao: String) -> void:
	print("  [%s] %s" % ["ok" if cond else "FALHOU", descricao])
	_ok = _ok and cond


func _fim(aprovado: bool, motivo: String) -> void:
	set_process(false)
	print("N10: %s %s" % ["APROVADO" if aprovado else "REPROVADO", motivo])
	DialogoManager.mostrar_fala = DialogoManager._mostrar_fala_padrao
	DialogoManager.escolher = DialogoManager._escolher_padrao
	if DisplayServer.get_name() == "headless":
		get_tree().quit()
