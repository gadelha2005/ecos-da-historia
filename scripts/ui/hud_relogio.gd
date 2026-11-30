class_name HudRelogio
extends CanvasLayer
## [N3/N6] HUD da fase 1982, no canto de cima à direita:
## - relógio com ponteiro e número (nunca só cor): quanto tempo do dia ainda sobra;
## - "Material da escola: 2/5" com os ícones dos 5 itens (apagados enquanto faltam);
## - os itens de troca que o Catalisador carrega agora.
## Quem chama atualizar() é a fase, sempre que o tempo ou os itens mudam.

const PASTA_ICONES: String = "res://assets/sprites/fase1982/itens/%s.png"

var grafo: GrafoFavores

var _mostrador: Control
var _rotulo_tempo: Label
var _rotulo_material: Label
var _icones: Dictionary = {}
var _rotulo_troca: Label
var _fracao: float = 1.0


func _ready() -> void:
	layer = 20
	_montar()


func atualizar() -> void:
	if grafo == null:
		return
	var total := int(grafo.dados.get("tempo_total", GameState.TEMPO_1982))
	var resto := clampi(GameState.tempo_restante, 0, total)
	_fracao = float(resto) / float(total)
	if Config.relogio_ligado:
		_rotulo_tempo.text = "Tempo do dia: %d de %d" % [resto, total]
	else:
		_rotulo_tempo.text = "Relógio desligado (%d de %d)" % [resto, total]
	_rotulo_tempo.add_theme_color_override("font_color", Color(1, 0.55, 0.45) if resto <= 6 else Color.WHITE)
	_mostrador.queue_redraw()
	_rotulo_material.text = "Material da escola: %d/5" % GameState.itens_escola.size()
	for item in _icones:
		var icone: TextureRect = _icones[item]
		var tem: bool = item in GameState.itens_escola
		icone.modulate = Color.WHITE if tem else Color(0.25, 0.25, 0.28, 0.9)
	var nomes: Array[String] = []
	for item in GameState.itens_troca:
		nomes.append(grafo.nome_item(item))
	_rotulo_troca.text = "Levando: " + (", ".join(nomes) if not nomes.is_empty() else "nada")


func _montar() -> void:
	var painel := PanelContainer.new()
	painel.anchor_left = 1.0
	painel.anchor_right = 1.0
	painel.offset_left = -520
	painel.offset_right = -16
	painel.offset_top = 16
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.12, 0.08, 0.06, 0.82)
	estilo.border_color = Color(0.95, 0.75, 0.2)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(8)
	estilo.set_content_margin_all(14)
	painel.add_theme_stylebox_override("panel", estilo)
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(painel)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 16)
	painel.add_child(linha)

	_mostrador = Control.new()
	_mostrador.custom_minimum_size = Vector2(96, 96)
	_mostrador.draw.connect(_desenhar_relogio)
	linha.add_child(_mostrador)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(coluna)
	_rotulo_tempo = _rotulo(26)
	coluna.add_child(_rotulo_tempo)
	_rotulo_material = _rotulo(24)
	coluna.add_child(_rotulo_material)
	var icones := HBoxContainer.new()
	icones.add_theme_constant_override("separation", 6)
	coluna.add_child(icones)
	for item in ["livros", "quadro", "carteiras", "mapa", "uniformes"]:
		var t := TextureRect.new()
		var caminho := PASTA_ICONES % item
		if ResourceLoader.exists(caminho):
			t.texture = load(caminho)
		t.custom_minimum_size = Vector2(48, 48)
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.tooltip_text = item
		icones.add_child(t)
		_icones[item] = t
	_rotulo_troca = _rotulo(20)
	_rotulo_troca.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_rotulo_troca)


## Mostrador: a fatia clara é o tempo que ainda sobra; o ponteiro anda no sentido horário.
func _desenhar_relogio() -> void:
	var c := Vector2(48, 48)
	_mostrador.draw_circle(c, 44, Color(0.95, 0.9, 0.78))
	var pontos := PackedVector2Array([c])
	var passos := 32
	for i in passos + 1:
		var a := -PI / 2 + TAU * (1.0 - _fracao) + TAU * _fracao * i / passos
		pontos.append(c + Vector2(cos(a), sin(a)) * 40)
	if _fracao > 0.0:
		_mostrador.draw_colored_polygon(pontos, Color(0.95, 0.75, 0.2) if _fracao > 0.25 else Color(0.9, 0.35, 0.25))
	for h in 12:
		var a := TAU * h / 12.0
		_mostrador.draw_line(c + Vector2(cos(a), sin(a)) * 36, c + Vector2(cos(a), sin(a)) * 42, Color(0.2, 0.15, 0.1), 2)
	var ang := -PI / 2 + TAU * (1.0 - _fracao)
	_mostrador.draw_line(c, c + Vector2(cos(ang), sin(ang)) * 34, Color(0.15, 0.1, 0.08), 4)
	_mostrador.draw_circle(c, 5, Color(0.15, 0.1, 0.08))
	_mostrador.draw_arc(c, 44, 0, TAU, 48, Color(0.3, 0.2, 0.12), 3)


func _rotulo(tamanho: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamanho)
	return l
