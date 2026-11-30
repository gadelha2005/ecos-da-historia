extends Node
## [P4] Autoload "Audio": música de fundo de cada cena e efeitos sonoros.
## As faixas e os efeitos são gerados por assets/originais/audio/gerar_audio.py.
##   Audio.tocar_musica("hub")        # troca com fade; a mesma faixa não reinicia
##   Audio.tocar_efeito("chave")
## A música troca sozinha quando a cena muda (CENAS abaixo). Cenas fora da lista (testes)
## mantêm a música que estava tocando. Barramentos: "Musica" e "Efeitos" (volume nas
## Configurações). Todo botão do jogo faz o som "botao" ao ser apertado.

const PASTA_MUSICA: String = "res://assets/audio/musica/"
const PASTA_EFEITOS: String = "res://assets/audio/efeitos/"
const CENAS: Dictionary = {
	"res://scenes/ui/menu_inicial.tscn": "menu",
	"res://scenes/ui/quem_e_catalisador.tscn": "menu",
	"res://scenes/hub/hub.tscn": "hub",
	"res://scenes/fases/fase_1904.tscn": "1904",
	"res://scenes/fases/fase_1973.tscn": "1973",
	"res://scenes/fases/fase_1979.tscn": "1979",
	"res://scenes/fases/fase_1982.tscn": "1982",
	"res://scenes/final/final.tscn": "final",
	"res://scenes/ui/creditos.tscn": "creditos",
}
const VOLUME_MUSICA_DB: float = -6.0
const DURACAO_FADE: float = 1.0
const VOZES_EFEITO: int = 8

var musica_atual: String = ""

var _players: Array[AudioStreamPlayer] = []
var _ativo: int = 0
var _efeitos: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _cena_vista: int = 0
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = _bus("Musica")
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)
	for i in VOZES_EFEITO:
		var e := AudioStreamPlayer.new()
		e.bus = _bus("Efeitos")
		add_child(e)
		_efeitos.append(e)
	GameState.chave_recebida.connect(func(_f: int) -> void: tocar_efeito("chave"))
	GameState.prova_recebida.connect(func(_id: String) -> void: tocar_efeito("item"))
	get_tree().node_added.connect(_on_node_added)


func _process(_delta: float) -> void:
	var cena := get_tree().current_scene
	if cena == null or cena.get_instance_id() == _cena_vista:
		return
	_cena_vista = cena.get_instance_id()
	var id: String = CENAS.get(cena.scene_file_path, "")
	if id != "":
		tocar_musica(id)


func tocar_musica(id: String, fade: float = DURACAO_FADE) -> void:
	if id == musica_atual:
		return
	var stream := _carregar(PASTA_MUSICA + id + ".ogg")
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	musica_atual = id
	if _tween and _tween.is_valid():
		_tween.kill()  # troca rápida: o fade anterior não pode parar a faixa nova
	var antigo := _players[_ativo]
	_ativo = 1 - _ativo
	var novo := _players[_ativo]
	novo.stop()
	novo.stream = stream
	novo.volume_db = -40.0
	novo.play()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(novo, "volume_db", VOLUME_MUSICA_DB, fade)
	if antigo.playing:
		_tween.tween_property(antigo, "volume_db", -60.0, fade)
		_tween.chain().tween_callback(antigo.stop)


func parar_musica(fade: float = DURACAO_FADE) -> void:
	musica_atual = ""
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	for p in _players:
		if p.playing:
			_tween.tween_property(p, "volume_db", -60.0, fade)
	_tween.chain().tween_callback(func() -> void:
		for p in _players:
			p.stop())


func tocar_efeito(id: String, volume_db: float = 0.0, tom: float = 1.0) -> void:
	var stream := _carregar(PASTA_EFEITOS + id + ".ogg")
	if stream == null:
		return
	var livre: AudioStreamPlayer = _efeitos[0]
	for e in _efeitos:
		if not e.playing:
			livre = e
			break
	livre.stream = stream
	livre.volume_db = volume_db
	livre.pitch_scale = tom
	livre.play()


func efeito(id: String) -> AudioStream:
	return _carregar(PASTA_EFEITOS + id + ".ogg")


func _on_node_added(no: Node) -> void:
	if no is BaseButton and not no.pressed.is_connected(_on_botao):
		no.pressed.connect(_on_botao)


func _on_botao() -> void:
	tocar_efeito("botao", -4.0)


func _carregar(caminho: String) -> AudioStream:
	if _cache.has(caminho):
		return _cache[caminho]
	if not ResourceLoader.exists(caminho):
		push_warning("Áudio não encontrado: " + caminho)
		_cache[caminho] = null
		return null
	var s: AudioStream = load(caminho)
	_cache[caminho] = s
	return s


func _bus(nome: String) -> StringName:
	return StringName(nome) if AudioServer.get_bus_index(nome) != -1 else &"Master"
