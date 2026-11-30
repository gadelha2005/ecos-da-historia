extends Node
## Teste da volta da fase 1982 e da porta de saída (N5.1): simula que o Catalisador já passou
## das quatro fases (três chaves encaixadas e a Chave da Educação na mão) e entra no hub pelo
## portal de 1982. O HubEventos encaixa a quarta chave e a zona da educação ganha cor. Depois
## é só andar até a porta de saída (no alto) e apertar E: as quatro chaves giram, a porta abre
## com luz, o laboratório inteiro ganha cor e o Catalisador sai para o campus (cena final).
## Abra esta cena e aperte F6.

const CENA_HUB: String = "res://scenes/hub/hub.tscn"


func _ready() -> void:
	GameState.reiniciar()
	GameState.nome_jogador = "Catalisador"
	GameState.intro_vista = true  # pula a intro do ECO: só a volta
	GameState.moradores_concluidos = GameState.MORADORES.size()
	for fase in [GameState.FASE_1904, GameState.FASE_1973, GameState.FASE_1979]:
		GameState.dar_chave(fase)
		GameState.encaixar_chave(fase)  # já estavam na porta
	for fase in [GameState.FASE_1973, GameState.FASE_1979, GameState.FASE_1982]:
		GameState.npcs_concluidos[fase] = GameState.SEQUENCIA[fase].size() if GameState.SEQUENCIA.has(fase) else 0
	GameState.dar_chave(GameState.FASE_1982)  # chave pega, ainda não encaixada
	SceneManager.trocar_cena.call_deferred(CENA_HUB, "Spawn_Portal1982")
