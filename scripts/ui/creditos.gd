class_name Creditos
extends Control
## [P2] Créditos (N5.4): texto rolando de baixo para cima, de data/textos/creditos.json.
## Abre pelo botão Créditos do menu inicial e no fim da cena final. Esc, Enter ou E pulam;
## no fim volta ao menu inicial.

signal terminou

const CAMINHO: String = "res://data/textos/creditos.json"
const CENA_MENU: String = "res://scenes/ui/menu_inicial.tscn"

## Pixels por segundo.
@export var velocidade: float = 70.0

var _coluna: VBoxContainer
var _saindo: bool = false


func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.05, 0.08)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
	if typeof(dados) != TYPE_DICTIONARY:
		dados = {}
	_coluna = VBoxContainer.new()
	_coluna.add_theme_constant_override("separation", 14)
	_coluna.custom_minimum_size.x = 1400
	add_child(_coluna)
	_texto(str(dados.get("titulo", "Ecos da História")), 96, Color(0.98, 0.86, 0.45))
	_espaco(60)
	for secao in dados.get("secoes", []):
		_texto(str(secao.get("titulo", "")), 46, Color(0.55, 0.8, 1.0))
		for linha in secao.get("linhas", []):
			_texto(str(linha), 36, Color(0.94, 0.94, 0.9))
		_espaco(50)
	_espaco(120)
	_texto(str(dados.get("fim", "")), 60, Color(0.98, 0.86, 0.45))

	var dica := Label.new()
	dica.text = "Esc para voltar ao menu"
	dica.add_theme_font_size_override("font_size", 26)
	dica.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	dica.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dica.offset_left = -380
	dica.offset_top = -56
	add_child(dica)
	_rolar.call_deferred()


func _rolar() -> void:
	var tela := get_viewport_rect().size
	_coluna.reset_size()
	_coluna.position = Vector2((tela.x - _coluna.size.x) * 0.5, tela.y * 0.6)
	var fim_y := -_coluna.size.y + tela.y * 0.4
	var tw := create_tween()
	tw.tween_property(_coluna, "position:y", fim_y, (tela.y - fim_y) / velocidade)
	tw.tween_interval(3.0)
	await tw.finished
	voltar_ao_menu()


func voltar_ao_menu() -> void:
	if _saindo:
		return
	_saindo = true
	terminou.emit()
	SceneManager.trocar_cena(CENA_MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		voltar_ao_menu()


func _texto(t: String, tamanho: int, cor: Color) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	_coluna.add_child(l)


func _espaco(altura: int) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = altura
	_coluna.add_child(c)
