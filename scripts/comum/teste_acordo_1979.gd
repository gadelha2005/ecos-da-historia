extends Node
## Atalho F6 só para a mesa de acordo de 1979 (L6): abre a mesa direto, como se as 6
## conversas já tivessem terminado. Teclas:
##   1 = confiança mínima de quem passou nas conversas (36 / 36)
##   2 = confiança máxima (48 / 48, todas as melhores respostas com provas)
##   3 = lados desequilibrados (48 comunidade / 36 empreendimento)
##   R = reabre a mesa com a confiança atual
## O resultado (aprovado, c, motivo e dica) aparece na tela.

const CENA_MESA: String = "res://scenes/ui/mesa_acordo.tscn"
const PERFIS: Dictionary = {
	KEY_1: {"comunidade": 36, "empreendimento": 36},
	KEY_2: {"comunidade": 48, "empreendimento": 48},
	KEY_3: {"comunidade": 48, "empreendimento": 36},
}

var _mesa: MesaAcordo
var _info: Label


func _ready() -> void:
	GameState.reiniciar()
	GameState.tensao_fase = 0
	var camada := CanvasLayer.new()
	camada.layer = 90
	add_child(camada)
	_info = Label.new()
	_info.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_info.offset_top = -120
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_theme_font_size_override("font_size", 22)
	_info.add_theme_color_override("font_outline_color", Color.BLACK)
	_info.add_theme_constant_override("outline_size", 6)
	camada.add_child(_info)
	_usar_perfil(PERFIS[KEY_1])


func _usar_perfil(confianca: Dictionary) -> void:
	GameState.confianca_lado = confianca.duplicate()
	_abrir()


func _abrir() -> void:
	if is_instance_valid(_mesa):
		_mesa.queue_free()
	var regras := MesaAcordo.carregar_regras()
	_info.text = "Confiança das conversas: comunidade %d · empreendimento %d · meta %d\n1 / 2 / 3 = trocar confiança · R = reabrir a mesa" % [
		GameState.confianca_lado["comunidade"], GameState.confianca_lado["empreendimento"],
		int(regras.get("confianca_minima", 60))]
	_mesa = load(CENA_MESA).instantiate()
	add_child(_mesa)
	var mesa := _mesa
	var r: Dictionary = await mesa.montar()
	if mesa != _mesa:
		return  # foi trocada por outra antes de confirmar
	_info.text = "%s · c = %d · motivo: %s\n%s\nR = reabrir a mesa · 1 / 2 / 3 = trocar confiança" % [
		"ACORDO APROVADO" if r["aprovado"] else "ACORDO RECUSADO", r["c"],
		r["motivo"] if r["motivo"] != "" else "-", r.get("dica", "")]


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if PERFIS.has(event.keycode):
		_usar_perfil(PERFIS[event.keycode])
	elif event.keycode == KEY_R:
		_abrir()
