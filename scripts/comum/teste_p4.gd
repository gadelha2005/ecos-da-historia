extends Node
## Teste do card P4 (áudio): barramentos Musica e Efeitos, música certa em cada cena (com
## troca ao mudar de cena), efeitos tocando, botões com som e o volume das Configurações.
## Roda com --headless (fecha sozinho e imprime APROVADO/REPROVADO).

const CENAS: Dictionary = {
	"res://scenes/ui/menu_inicial.tscn": "menu",
	"res://scenes/hub/hub.tscn": "hub",
	"res://scenes/fases/fase_1904.tscn": "1904",
	"res://scenes/fases/fase_1973.tscn": "1973",
	"res://scenes/fases/fase_1979.tscn": "1979",
	"res://scenes/fases/fase_1982.tscn": "1982",
	"res://scenes/final/final.tscn": "final",
	"res://scenes/ui/creditos.tscn": "creditos",
}

var _ok: bool = true


func _ready() -> void:
	if get_tree().current_scene == self:
		var executor: Node = (get_script() as GDScript).new()
		executor.name = "ExecutorP4"
		get_tree().root.add_child.call_deferred(executor)
		return
	_rodar.call_deferred()


func _process(_delta: float) -> void:
	if Mensagem.esta_aberta():
		Mensagem._avancar.emit()


func _rodar() -> void:
	_checar(AudioServer.get_bus_index("Musica") != -1 and AudioServer.get_bus_index("Efeitos") != -1, "barramentos Musica e Efeitos")
	GameState.reiniciar()
	GameState.nome_jogador = "Teste"
	GameState.intro_vista = true
	for cena in CENAS:
		SceneManager.trocar_cena(cena, "Spawn_Inicio")
		while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != cena:
			await get_tree().process_frame
		while SceneManager._trocando:
			await get_tree().process_frame
		for i in 3:
			await get_tree().process_frame  # o Audio percebe a cena nova no _process
		var id: String = CENAS[cena]
		var tocando := false
		for p in Audio._players:
			if p.playing and p.stream and p.stream.resource_path.ends_with("/%s.ogg" % id):
				tocando = true
		_checar(Audio.musica_atual == id and tocando, "música '%s' em %s (atual: %s, tocando: %s)" % [id, cena.get_file(), Audio.musica_atual, tocando])
		_checar(Audio._players[Audio._ativo].bus == &"Musica", "música no barramento Musica")
	for ef in ["botao", "chave", "item", "fechadura", "portal", "porta_abrir", "acerto", "erro", "tensao", "relogio", "card"]:
		_checar(Audio.efeito(ef) != null, "efeito '%s' existe" % ef)
	var antes := _tocando_efeitos()
	GameState.dar_chave(GameState.FASE_1904)
	_checar(_tocando_efeitos() > antes, "chave recebida toca som")
	var botao := Button.new()
	add_child(botao)
	antes = _tocando_efeitos()
	botao.pressed.emit()
	_checar(_tocando_efeitos() > antes, "botão toca som")
	var antigo := Config.volume_musica
	Config.definir_volume_musica(50)
	_checar(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")) - linear_to_db(0.5)) < 0.01, "volume da música nas Configurações")
	Config.definir_volume_musica(antigo)
	print("P4: %s" % ("APROVADO" if _ok else "REPROVADO"))
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


func _tocando_efeitos() -> int:
	var n := 0
	for e in Audio._efeitos:
		if e.playing:
			n += 1
	return n


func _checar(cond: bool, descricao: String) -> void:
	print("  [%s] %s" % ["ok" if cond else "FALHOU", descricao])
	_ok = _ok and cond
