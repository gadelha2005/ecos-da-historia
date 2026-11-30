class_name MarcoEpoca
extends Area2D
## [P1] Totem de uma época no campus de 2026 (N5.2). Interagir mostra o que aquela época
## deixou no campus (data/textos/final.json, lista "marcos", na ordem 1904 ... 1982).

signal lido(fase: int)

@export_range(0, 3) var fase: int = 0

var foi_lido: bool = false


func _ready() -> void:
	add_to_group("interagivel")


func interagir(jogador: Player) -> void:
	var cena := get_tree().current_scene
	var marcos: Array = []
	if cena is CenaFinal:
		marcos = cena.textos.get("marcos", [])
	if fase >= marcos.size():
		return
	var m: Dictionary = marcos[fase]
	jogador.pode_mover = false
	await Mensagem.mostrar([str(m.get("texto", ""))], str(m.get("titulo", "")))
	jogador.pode_mover = true
	foi_lido = true
	lido.emit(fase)
