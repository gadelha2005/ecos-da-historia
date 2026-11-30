class_name Passeio
extends Node2D
## [P1] Faz os filhos Seguidor (estudantes, crianças) passearem sozinhos dentro de `area`:
## cada um anda até um ponto sorteado (A* do I6), espera um pouco e sorteia outro.

@export var area: Rect2 = Rect2(0, 0, 640, 400)
@export var espera_min: float = 0.6
@export var espera_max: float = 2.5
## Tempo máximo andando até um ponto (se ficar preso, sorteia outro).
@export var limite_trecho: float = 8.0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = hash(name)
	for filho in get_children():
		if filho is Seguidor:
			_laco(filho)


func _laco(s: Seguidor) -> void:
	# o Seguidor monta a grade de A* dois quadros de física depois de entrar
	for i in 3:
		if not await _quadro():
			return
	while is_instance_valid(s):
		s.ir_para(Vector2(
			_rng.randf_range(area.position.x, area.end.x),
			_rng.randf_range(area.position.y, area.end.y)))
		var limite := Time.get_ticks_msec() + int(limite_trecho * 1000)
		if not await _quadro():
			return
		while is_instance_valid(s) and s.esta_andando() and Time.get_ticks_msec() < limite:
			if not await _quadro():
				return
		if not is_inside_tree():
			return
		await get_tree().create_timer(_rng.randf_range(espera_min, espera_max)).timeout


## Espera um quadro de física. Devolve false se a cena já saiu da árvore (troca de cena).
func _quadro() -> bool:
	if not is_inside_tree():
		return false
	await get_tree().physics_frame
	return is_inside_tree()
