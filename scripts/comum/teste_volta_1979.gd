extends Node
## Teste da volta da fase 1979: simula que o Catalisador já passou das fases 1, 2 e 3
## (chaves da Saúde e da Cultura encaixadas, acordo da mata assinado e Chave do Meio Ambiente
## na mão) e entra no hub pelo portal de 1979. No hub, o HubEventos faz a sequência: a chave
## encaixa na terceira fechadura, a zona da natureza ganha cor (três zonas coloridas), o slot
## do HUD pisca e o quarto portal (1982, dourado) acende.
## Abra esta cena e aperte F6.

const CENA_HUB: String = "res://scenes/hub/hub.tscn"


func _ready() -> void:
	GameState.reiniciar()
	GameState.nome_jogador = "Catalisador"
	GameState.intro_vista = true  # pula a intro do ECO: só a volta
	GameState.moradores_concluidos = GameState.MORADORES.size()
	for fase in [GameState.FASE_1904, GameState.FASE_1973]:
		GameState.dar_chave(fase)
		GameState.encaixar_chave(fase)  # já estavam na porta
	GameState.npcs_concluidos[GameState.FASE_1973] = GameState.SEQUENCIA[GameState.FASE_1973].size()
	GameState.npcs_concluidos[GameState.FASE_1979] = GameState.SEQUENCIA[GameState.FASE_1979].size()
	GameState.dar_chave(GameState.FASE_1979)  # chave pega, ainda não encaixada
	SceneManager.trocar_cena.call_deferred(CENA_HUB, "Spawn_Portal1979")
