class_name CenaFinal
extends CenaJogavel
## [P1] Cena final (N5.1 a N5.3): o Catalisador sai do laboratório para o campus de 2026.
## O campus começa cinza e ganha cor em ondas, como uma linha do tempo ao contrário:
## 1904, 1973, 1979, 1982 e, por fim, a Unifor de hoje (o filtro cor_zona do K1, com a
## câmera em arco do K7 visitando cada recorte). Depois o jogador anda livre pelo campus,
## lê os totens das épocas e, ao sair pelo portão principal, o ECO se despede, a câmera
## sobe ao entardecer, aparece "A história continua a ecoar." e entram os créditos (P2).
## Falas em data/textos/final.json.

signal ondas_terminaram
signal jogo_terminou

const CAMINHO_TEXTOS: String = "res://data/textos/final.json"
const CENA_CREDITOS: String = "res://scenes/ui/creditos.tscn"
const LIMITES_MAPA: Rect2i = Rect2i(0, 0, 640, 400)
## Na ordem das fases: 0 = 1904 ... 3 = 1982.
const ZONAS: Array[String] = ["Zonas/Zona_1904", "Zonas/Zona_1973", "Zonas/Zona_1979", "Zonas/Zona_1982"]

@export var filtro_cor: FiltroCor
## Estudantes e crianças que aparecem quando o campus de hoje ganha cor.
@export var passantes: Node2D
@export var saida: Area2D
@export var duracao_onda: float = 1.6
@export var duracao_camera: float = 1.4
## Desliga as esperas longas (para o teste automático).
@export var rapido: bool = false

var textos: Dictionary = {}
var em_passeio: bool = false

var _terminando: bool = false
var _branco: ColorRect
var _dica: Label
var _frase: Label
var _entardecer: CanvasModulate


func _ready() -> void:
	super._ready()
	textos = _carregar_textos()
	jogador.definir_limites(LIMITES_MAPA)
	jogador.pode_mover = false
	if filtro_cor:
		for fase in ZONAS.size():
			var zona := get_node(ZONAS[fase]) as ColorRect
			filtro_cor.definir_zona(fase, Rect2(zona.global_position, zona.size))
			filtro_cor.definir_t(fase, 0.0)
		filtro_cor.definir_t_geral(0.0)
	if passantes:
		passantes.visible = false
	if saida:
		saida.body_entered.connect(_on_saida)
	_montar_tela()
	_comecar.call_deferred()


func _comecar() -> void:
	# o clarão da porta do hub se desfaz aqui
	var tw := create_tween()
	tw.tween_property(_branco, "color:a", 0.0, 0.2 if rapido else 1.2)
	await tw.finished
	await ondas()


## N5.2: as ondas de cor, uma época de cada vez, e depois o campus de hoje.
func ondas() -> void:
	var camera := jogador.get_node("Camera2D") as Camera2D
	await _eco(_linhas("chegada"))
	var ondas_txt: Array = textos.get("ondas", [])
	for fase in ZONAS.size():
		var zona := get_node(ZONAS[fase]) as ColorRect
		var centro := zona.global_position + zona.size * 0.5
		await CameraBezier.mover_para(camera, _dentro_dos_limites(centro, camera), _t(duracao_camera))
		if filtro_cor:
			await filtro_cor.animar_zona(fase, _t(duracao_onda))
		if fase < ondas_txt.size():
			await _eco(_trocar_nome(ondas_txt[fase]))
	await CameraBezier.voltar_ao_jogador(camera, _t(duracao_camera))

	# o campus de hoje: tudo o que fica fora dos recortes, e as pessoas
	if passantes:
		passantes.visible = true
		passantes.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	if filtro_cor:
		tw.tween_method(filtro_cor.definir_t_geral, 0.0, 1.0, _t(duracao_onda * 1.5))
	if passantes:
		tw.tween_property(passantes, "modulate:a", 1.0, _t(duracao_onda))
	await tw.finished
	await _eco(_linhas("hoje"))
	ondas_terminaram.emit()
	_liberar_passeio()


func _liberar_passeio() -> void:
	em_passeio = true
	jogador.pode_mover = true
	_dica.text = str(textos.get("dica_passeio", ""))
	_dica.visible = _dica.text != ""


func _on_saida(corpo: Node) -> void:
	if corpo == jogador and em_passeio:
		epilogo()


## N5.3: despedida do ECO, câmera sobe ao entardecer, frase final e créditos.
func epilogo() -> void:
	if _terminando:
		return
	_terminando = true
	em_passeio = false
	jogador.pode_mover = false
	_dica.visible = false
	await _eco(_linhas("despedida"))

	var camera := jogador.get_node("Camera2D") as Camera2D
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_entardecer, "color", Color(1.0, 0.82, 0.62), _t(3.0))
	tw.tween_property(camera, "zoom", Vector2(3, 3), _t(3.0)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(camera, "offset", Vector2(0, -40), _t(3.0)).set_trans(Tween.TRANS_SINE)
	await tw.finished

	_frase.text = str(textos.get("frase_final", "A história continua a ecoar."))
	var tf := create_tween()
	tf.tween_property(_frase, "modulate:a", 1.0, _t(1.5))
	tf.tween_interval(_t(3.0))
	await tf.finished
	jogo_terminou.emit()
	if ResourceLoader.exists(CENA_CREDITOS):
		SceneManager.trocar_cena(CENA_CREDITOS)


# --- apoio ---

func _t(segundos: float) -> float:
	return 0.05 if rapido else segundos


func _dentro_dos_limites(alvo: Vector2, camera: Camera2D) -> Vector2:
	# a câmera para onde ficaria com os limites ligados, para não dar tranco no fim do arco
	var meia := get_viewport().get_visible_rect().size / camera.zoom * 0.5
	return Vector2(
		clampf(alvo.x, LIMITES_MAPA.position.x + meia.x, LIMITES_MAPA.end.x - meia.x),
		clampf(alvo.y, LIMITES_MAPA.position.y + meia.y, LIMITES_MAPA.end.y - meia.y))


func _eco(linhas: Array) -> void:
	if not linhas.is_empty():
		await Mensagem.eco(linhas)


func _linhas(grupo: String) -> Array:
	return _trocar_nome(textos.get(grupo, []))


func _trocar_nome(v: Variant) -> Array:
	var nome := GameState.nome_jogador if GameState.nome_jogador != "" else "Catalisador"
	var saida_linhas: Array = []
	if v is Array:
		for linha in v:
			saida_linhas.append(str(linha).replace("{nome}", nome))
	return saida_linhas


func _carregar_textos() -> Dictionary:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO_TEXTOS))
	if typeof(dados) != TYPE_DICTIONARY:
		push_error("Textos inválidos em " + CAMINHO_TEXTOS)
		return {}
	return dados


func _montar_tela() -> void:
	_entardecer = CanvasModulate.new()
	_entardecer.color = Color.WHITE
	add_child(_entardecer)

	var camada := CanvasLayer.new()
	camada.layer = 60
	add_child(camada)

	_dica = Label.new()
	_dica.visible = false
	_dica.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_dica.offset_top = 24
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_font_size_override("font_size", 34)
	_dica.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05))
	_dica.add_theme_constant_override("outline_size", 10)
	camada.add_child(_dica)

	_frase = Label.new()
	_frase.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_frase.offset_top = 140
	_frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_frase.add_theme_font_size_override("font_size", 84)
	_frase.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	_frase.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.05))
	_frase.add_theme_constant_override("outline_size", 18)
	_frase.modulate.a = 0.0
	camada.add_child(_frase)

	var topo := CanvasLayer.new()
	topo.layer = 90
	add_child(topo)
	_branco = ColorRect.new()
	_branco.color = Color(1, 1, 0.96, 1)
	_branco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_branco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(_branco)
