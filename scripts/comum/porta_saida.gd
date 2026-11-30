class_name PortaSaida
extends Area2D
## [K3] Porta de saída do laboratório com 4 fechaduras (uma por época, 0 = 1904 ... 3 = 1982).
## encaixar(fase): a chave aparece, desliza até a fechadura, gira e a fechadura acende
## (no fim chama GameState.encaixar_chave). No _ready, as fechaduras já encaixadas aparecem
## preenchidas sem animação. Com as 4 encaixadas, interagir abre a porta e vai para o final.
## [P1] N5.1: as chaves giram, a porta (sprite do hub) se abre com luz, o laboratório inteiro
## ganha cor, o ECO fala e o Catalisador anda até a luz. Clarão branco e cena final.

signal chave_encaixada(fase: int)
signal porta_aberta

const CENA_FINAL := "res://scenes/final/final.tscn"
const CAMINHO_TEXTOS := "res://data/textos/final.json"
const PORTA_ABERTA: Texture2D = preload("res://assets/sprites/hub/lab/porta_aberta.png")
const LUZ_PORTA: Texture2D = preload("res://assets/sprites/hub/lab/luz_porta.png")
## Arte do K9 (Leo): fechaduras 8x8 e chaves 16x16, na ordem das épocas.
const FECHADURA_VAZIA: Texture2D = preload("res://assets/sprites/hub/chaves/fechadura_vazia.png")
const FECHADURAS: Array[Texture2D] = [
	preload("res://assets/sprites/hub/chaves/fechadura_saude.png"),     # 1904 Saúde
	preload("res://assets/sprites/hub/chaves/fechadura_cultura.png"),   # 1973 Cultura
	preload("res://assets/sprites/hub/chaves/fechadura_ambiente.png"),  # 1979 Meio ambiente
	preload("res://assets/sprites/hub/chaves/fechadura_educacao.png"),  # 1982 Educação
]
const CHAVES: Array[Texture2D] = [
	preload("res://assets/sprites/hub/chaves/chave_saude.png"),
	preload("res://assets/sprites/hub/chaves/chave_cultura.png"),
	preload("res://assets/sprites/hub/chaves/chave_ambiente.png"),
	preload("res://assets/sprites/hub/chaves/chave_educacao.png"),
]
## Escala da chave durante a animação (a arte tem 16x16; a porta tem 32 de largura).
const ESCALA_CHAVE := Vector2(0.75, 0.75)

## Sprite da porta desenhada no hub (troca pela porta aberta). Opcional.
@export var sprite_porta: Sprite2D
## Filtro de cor do hub: o laboratório inteiro ganha cor quando a porta abre. Opcional.
@export var filtro_cor: Node

var _ocupada: bool = false

@onready var fechaduras: Array[Sprite2D] = [
	$Fechaduras/Fechadura0, $Fechaduras/Fechadura1, $Fechaduras/Fechadura2, $Fechaduras/Fechadura3,
]
@onready var folha: ColorRect = $ColorRect
@onready var som: AudioStreamPlayer2D = $Som


func _ready() -> void:
	som.stream = Audio.efeito("fechadura")
	if som.stream == null:
		som.stream = _som_clique()
	for fase in fechaduras.size():
		_pintar(fase, GameState.chaves_encaixadas[fase])


func encaixadas() -> int:
	return GameState.chaves_encaixadas.count(true)


## Anima a chave da época `fase` entrando na fechadura. Use com await.
func encaixar(fase: int) -> void:
	if GameState.chaves_encaixadas[fase] or _ocupada:
		return
	_ocupada = true
	var fechadura := fechaduras[fase]
	var chave := Sprite2D.new()
	chave.texture = CHAVES[fase]
	chave.scale = ESCALA_CHAVE
	chave.z_index = 1
	chave.position = fechadura.position + Vector2(0, 30)
	chave.modulate.a = 0.0
	add_child(chave)

	var tw := create_tween()
	tw.tween_property(chave, "modulate:a", 1.0, 0.2)
	tw.tween_property(chave, "position", fechadura.position, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(som.play)
	tw.tween_property(chave, "rotation", PI / 2.0, 0.25).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(_pintar.bind(fase, true))
	tw.tween_property(fechadura, "scale", Vector2(1.5, 1.5), 0.1)
	tw.parallel().tween_property(chave, "modulate:a", 0.0, 0.15)
	tw.tween_property(fechadura, "scale", Vector2.ONE, 0.15)
	await tw.finished
	chave.queue_free()

	GameState.encaixar_chave(fase)
	chave_encaixada.emit(fase)
	_ocupada = false


## As quatro fechaduras giram juntas e a porta se abre (N5). Use com await.
func abrir() -> void:
	_ocupada = true
	var tw := create_tween().set_parallel(true)
	for f in fechaduras:
		tw.tween_property(f, "rotation", f.rotation + PI / 2.0, 0.4).set_trans(Tween.TRANS_BACK)
	tw.chain().tween_callback(som.play)
	tw.chain().tween_interval(0.2)
	tw.chain().tween_property(folha, "scale:y", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property($Fechaduras, "modulate:a", 0.0, 0.3)
	tw.chain().tween_interval(0.3)
	await tw.finished
	porta_aberta.emit()


func interagir(jogador: Player) -> void:
	if _ocupada:
		return
	jogador.pode_mover = false
	var faltam := GameState.TOTAL_FASES - encaixadas()
	if faltam <= 0:
		await abrir()
		await _sair_pela_luz(jogador)
		if not _ir_para(CENA_FINAL):
			jogador.pode_mover = true
		return
	await _mostrar(["Falta 1 chave." if faltam == 1 else "Faltam %d chaves." % faltam])
	jogador.pode_mover = true


func _unhandled_input(event: InputEvent) -> void:
	# atalho de debug: F9 dá todas as chaves (só em build de debug)
	if OS.is_debug_build() and event is InputEventKey and event.pressed and event.keycode == KEY_F9:
		for i in GameState.TOTAL_FASES:
			GameState.dar_chave(i)
		print("Debug: todas as chaves liberadas")


## N5.1: porta aberta com luz, laboratório colorido, fala do ECO e o Catalisador entra na luz.
func _sair_pela_luz(jogador: Player) -> void:
	Audio.tocar_efeito("porta_abrir")
	var luz: Sprite2D = null
	if sprite_porta:
		sprite_porta.texture = PORTA_ABERTA
		luz = Sprite2D.new()
		luz.texture = LUZ_PORTA
		luz.centered = false
		luz.offset = Vector2(-48, -26)
		luz.z_index = 5
		var mistura := CanvasItemMaterial.new()
		mistura.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		luz.material = mistura
		luz.modulate.a = 0.0
		sprite_porta.add_child(luz)
	var tw := create_tween().set_parallel(true)
	if luz:
		tw.tween_property(luz, "modulate:a", 1.0, 1.2)
	if filtro_cor and filtro_cor.has_method("definir_t_geral"):
		var geral: float = filtro_cor.valor_t_geral()
		tw.tween_method(filtro_cor.definir_t_geral, geral, 1.0, 1.5)
		for fase in GameState.TOTAL_FASES:
			filtro_cor.animar_zona(fase, 1.5)
	var cena := get_tree().current_scene
	if cena and cena.has_method("colorir_laboratorio"):
		cena.colorir_laboratorio(1.5)
	await tw.finished

	var mensagem := get_node_or_null("/root/Mensagem")
	var falas := _falas("porta")
	if mensagem and not falas.is_empty():
		await mensagem.eco(falas)

	if jogador and sprite_porta:
		jogador.collision_mask = 0
		var porta_pos := sprite_porta.global_position
		await jogador.andar_ate(Vector2(porta_pos.x, jogador.global_position.y), 50.0)
		var entrar := create_tween().set_parallel(true)
		entrar.tween_property(jogador, "modulate:a", 0.0, 0.9)
		jogador.andar_ate(porta_pos + Vector2(0, 2), 30.0)
		await entrar.finished
	await _clarao()


## Tela branca que cobre tudo antes de trocar para a cena final.
func _clarao() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 90
	var branco := ColorRect.new()
	branco.color = Color(1, 1, 0.96, 0)
	branco.set_anchors_preset(Control.PRESET_FULL_RECT)
	branco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(branco)
	get_tree().current_scene.add_child(camada)
	var tw := create_tween()
	tw.tween_property(branco, "color:a", 1.0, 0.8)
	await tw.finished


func _falas(grupo: String) -> Array[String]:
	var saida: Array[String] = []
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO_TEXTOS)) if FileAccess.file_exists(CAMINHO_TEXTOS) else null
	if dados is Dictionary:
		var nome := GameState.nome_jogador if GameState.nome_jogador != "" else "Catalisador"
		for linha in dados.get(grupo, []):
			saida.append(str(linha).replace("{nome}", nome))
	return saida


func _pintar(fase: int, cheia: bool) -> void:
	fechaduras[fase].texture = FECHADURAS[fase] if cheia else FECHADURA_VAZIA


func _ir_para(caminho: String, spawn: String = "") -> bool:
	if ResourceLoader.exists(caminho):
		SceneManager.trocar_cena(caminho, spawn)
		return true
	print("Ainda não existe: ", caminho)
	return false


func _mostrar(linhas: Array[String]) -> void:
	if linhas.is_empty():
		return
	var mensagem := get_node_or_null("/root/Mensagem")
	if mensagem:
		await mensagem.mostrar(linhas)
	else:
		print("\n".join(linhas))


## Som provisório de "clique" da fechadura (onda quadrada curta), até entrar o áudio de verdade.
func _som_clique() -> AudioStreamWAV:
	var taxa := 22050
	var n := int(taxa * 0.09)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	for i in n:
		var t := float(i) / taxa
		var onda := 1.0 if fmod(t * (880.0 - 400.0 * t / 0.09), 1.0) < 0.5 else -1.0
		var amostra := int(onda * exp(-t * 40.0) * 9000.0)
		dados.encode_s16(i * 2, amostra)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = taxa
	wav.data = dados
	return wav
