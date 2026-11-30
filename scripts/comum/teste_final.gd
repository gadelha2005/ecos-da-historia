extends Node
## Atalho para ver a cena final sem jogar as fases (rode com F6): dá e encaixa as quatro
## chaves e entra direto no campus de 2026 (ondas de cor, passeio, despedida e créditos).

const CENA_FINAL: String = "res://scenes/final/final.tscn"


func _ready() -> void:
	GameState.reiniciar()
	GameState.nome_jogador = "Catalisador"
	GameState.intro_vista = true
	for fase in GameState.TOTAL_FASES:
		GameState.dar_chave(fase)
		GameState.encaixar_chave(fase)
	SceneManager.trocar_cena.call_deferred(CENA_FINAL, "Spawn_Inicio")
