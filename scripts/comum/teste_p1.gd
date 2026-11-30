extends Node
## Teste dos cards P1, P2 e P3: a porta de saída e o final, jogados sozinhos.
## Volta da fase 1982 (a quarta chave encaixa), interagir com a porta: as chaves giram, a porta
## do hub vira a porta aberta com luz, o laboratório inteiro ganha cor (t_geral = 1) e o
## Catalisador sai para o campus. Na cena final: as quatro ondas de cor e o campus de hoje,
## passantes andando, totem de época, saída pelo portão, frase final, créditos e menu.
## Roda com --headless (fecha sozinho e imprime APROVADO/REPROVADO).

const CENA_HUB: String = "res://scenes/hub/hub.tscn"
const CENA_FINAL: String = "res://scenes/final/final.tscn"
const CENA_CREDITOS: String = "res://scenes/ui/creditos.tscn"
const CENA_MENU: String = "res://scenes/ui/menu_inicial.tscn"
const LIMITE_SEGUNDOS: float = 240.0

var _tempo: float = 0.0
var _ok: bool = true


func _ready() -> void:
	if get_tree().current_scene == self:
		set_process(false)
		var executor: Node = (get_script() as GDScript).new()
		executor.name = "ExecutorP1"
		get_tree().root.add_child.call_deferred(executor)
		return
	_rodar.call_deferred()


func _process(delta: float) -> void:
	_tempo += delta
	if Mensagem.esta_aberta():
		Mensagem._avancar.emit()
	if _tempo > LIMITE_SEGUNDOS:
		_fim(false, "tempo esgotado")


func _rodar() -> void:
	GameState.reiniciar()
	GameState.nome_jogador = "Teste"
	GameState.intro_vista = true
	for f in [GameState.FASE_1904, GameState.FASE_1973, GameState.FASE_1979]:
		GameState.dar_chave(f)
		GameState.encaixar_chave(f)
	GameState.dar_chave(GameState.FASE_1982)
	Engine.time_scale = 4.0

	SceneManager.trocar_cena(CENA_HUB, "Spawn_Portal1982")
	await _esperar_cena(CENA_HUB)
	var hub := get_tree().current_scene
	var eventos: HubEventos = hub.get_node("HubEventos")
	await _esperar(func() -> bool: return GameState.chaves_encaixadas.count(true) == 4 and not eventos.esta_ocupado(), 30.0)
	_checar(GameState.chaves_encaixadas.count(true) == 4, "volta de 1982: a quarta chave encaixou")

	var porta: PortaSaida = hub.get_node("Porta")
	var jogador: Player = hub.get_node("Player")
	var filtro: FiltroCor = hub.get_node("FiltroCor")
	_checar(porta.sprite_porta != null and porta.filtro_cor != null, "porta ligada ao sprite e ao filtro do hub")
	_checar(filtro.valor_t_geral() < 0.5, "laboratório ainda cinza antes de abrir")
	porta.interagir(jogador)
	var abriu := false
	var geral := 0.0
	var andou := false
	var y0 := jogador.global_position.y
	while get_tree().current_scene == hub:
		if is_instance_valid(porta) and porta.sprite_porta.texture == PortaSaida.PORTA_ABERTA:
			abriu = true
		if is_instance_valid(filtro):
			geral = maxf(geral, filtro.valor_t_geral())
		if is_instance_valid(jogador) and jogador.global_position.y < y0 - 4.0:
			andou = true
		await get_tree().process_frame
	_checar(abriu, "N5.1: a porta do hub vira a porta aberta com luz")
	_checar(geral >= 0.99, "N5.1: o laboratório inteiro ganha cor (t_geral %.2f)" % geral)
	_checar(andou, "N5.1: o Catalisador anda até a luz")

	await _esperar_cena(CENA_FINAL)
	var cena: CenaFinal = get_tree().current_scene
	var fcor: FiltroCor = cena.filtro_cor
	_checar(fcor.valor_t(0) == 0.0 and fcor.valor_t_geral() == 0.0, "N5.2: o campus começa cinza")
	var ordem: Array[int] = []
	while not cena.em_passeio:
		for f in 4:
			if fcor.valor_t(f) >= 1.0 and not (f in ordem):
				ordem.append(f)
		await get_tree().process_frame
		if _tempo > LIMITE_SEGUNDOS:
			return
	_checar(ordem == [0, 1, 2, 3], "N5.2: ondas na ordem 1904, 1973, 1979, 1982 (%s)" % str(ordem))
	_checar(fcor.valor_t_geral() >= 0.99, "N5.2: depois o campus de hoje ganha cor")
	_checar(cena.passantes.visible and cena.passantes.modulate.a >= 0.99, "estudantes e crianças aparecem")
	_checar(cena.jogador.pode_mover, "passeio livre liberado")

	var est: Node2D = cena.get_node("Cenario/Passantes/Estudantes/Estudante1")
	var p0 := est.global_position
	await get_tree().create_timer(2.0).timeout
	_checar(est.global_position.distance_to(p0) > 4.0, "estudante passeia pelo campus (A*)")
	var arte: AnimatedSprite2D = est.get_node("AnimatedSprite2D")
	_checar(arte.sprite_frames.resource_path.ends_with("final/morador_estudante_1.tres"), "arte de 2026 carregada (P3)")

	var marco: MarcoEpoca = cena.get_node("Cenario/Marco1979/Leitura")
	await marco.interagir(cena.jogador)
	_checar(marco.foi_lido, "totem de 1979 conta o que a época deixou")

	cena.jogador.global_position = cena.saida.global_position
	await _esperar(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == CENA_CREDITOS, 40.0)
	_checar(get_tree().current_scene.scene_file_path == CENA_CREDITOS, "N5.3/N5.4: portão, frase final e créditos")
	var creditos: Creditos = get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	creditos.voltar_ao_menu()
	await _esperar_cena(CENA_MENU)
	var menu := get_tree().current_scene
	_checar(menu.has_node("%BotaoCreditos"), "P2: botão Créditos no menu inicial")
	Engine.time_scale = 1.0
	_fim(_ok, "")


func _esperar(cond: Callable, limite: float) -> void:
	var fim := Time.get_ticks_msec() + int(limite * 1000)
	while not cond.call() and Time.get_ticks_msec() < fim:
		await get_tree().process_frame


func _esperar_cena(caminho: String) -> void:
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != caminho:
		await get_tree().process_frame


func _checar(cond: bool, descricao: String) -> void:
	print("  [%s] %s" % ["ok" if cond else "FALHOU", descricao])
	_ok = _ok and cond


func _fim(aprovado: bool, motivo: String) -> void:
	set_process(false)
	Engine.time_scale = 1.0
	print("P1: %s %s" % ["APROVADO" if aprovado else "REPROVADO", motivo])
	if DisplayServer.get_name() == "headless":
		get_tree().quit()
