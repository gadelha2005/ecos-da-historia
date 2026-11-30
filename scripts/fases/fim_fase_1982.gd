class_name FimFase1982
extends Node
## [N9] Fim da fase 1982 (N4.6 e N4.7): os portões da Escola Yolanda Queiroz abrem, as
## crianças entram andando sozinhas até a porta (A* do I6, Seguidor), o Professor abre os
## braços e aparece a Chave da Educação (livro e capelo). Card "Você sabia?" e volta ao hub
## no Spawn_Portal1982: a última chave encaixa, a zona da educação ganha cor e a porta fica livre.

signal fase_concluida

const CAMINHO_TEXTOS: String = "res://data/textos/fim_fase_1982.json"
const CENA_CARD: String = "res://scenes/ui/card_saber.tscn"
const CENA_HUB: String = "res://scenes/hub/hub.tscn"
const SPAWN_HUB: String = "Spawn_Portal1982"
const ICONE_CHAVE: Texture2D = preload("res://assets/sprites/hub/chaves/chave_educacao.png")
const ESPERA_CRIANCAS: float = 6.0

## Portão fechado da escola (some quando abre).
@export var portao: Node2D
## Crianças (Seguidor) que entram na escola.
@export var criancas: Array[Node] = []
## Ponto na porta da escola para onde as crianças andam.
@export var porta_escola: Node2D

var _concluindo: bool = false


func concluir() -> void:
	if _concluindo:
		return
	_concluindo = true
	for jogador in get_tree().get_nodes_in_group("jogador"):
		jogador.set("pode_mover", false)

	var textos := _carregar_textos()
	var mensagem := get_node_or_null("/root/Mensagem")
	if mensagem:
		await mensagem.eco(["Dia seguinte, 2 de junho de 1982."])
	if portao:
		portao.visible = false
		for filho in portao.get_children():
			if filho is CollisionShape2D:
				filho.set_deferred("disabled", true)
	await _criancas_entram()

	for fala in textos.get("fechamento", []):
		var linha := str(fala.get("texto", "")).replace("{nome}", _nome_jogador())
		if mensagem:
			await mensagem.mostrar([linha], str(fala.get("falante", "")))

	GameState.dar_chave(GameState.FASE_1982)

	var card: CardSaber = load(CENA_CARD).instantiate()
	get_tree().root.add_child(card)
	await card.mostrar(textos.get("saber", {}), ICONE_CHAVE, str(textos.get("chave", "")))

	fase_concluida.emit()
	SceneManager.trocar_cena(CENA_HUB, SPAWN_HUB)


func _criancas_entram() -> void:
	if porta_escola == null or criancas.is_empty():
		return
	var restantes := [criancas.size()]
	for c in criancas:
		c.visible = true
		c.chegou.connect(func() -> void:
			restantes[0] -= 1
			c.visible = false, CONNECT_ONE_SHOT)
		c.ir_para(porta_escola.global_position)
	var limite := Time.get_ticks_msec() + int(ESPERA_CRIANCAS * 1000)
	while restantes[0] > 0 and Time.get_ticks_msec() < limite:
		await get_tree().process_frame
	for c in criancas:
		c.visible = false


func _nome_jogador() -> String:
	return GameState.nome_jogador if GameState.nome_jogador != "" else "Catalisador"


func _carregar_textos() -> Dictionary:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO_TEXTOS))
	if typeof(dados) != TYPE_DICTIONARY:
		push_error("JSON inválido em " + CAMINHO_TEXTOS)
		return {}
	return dados
