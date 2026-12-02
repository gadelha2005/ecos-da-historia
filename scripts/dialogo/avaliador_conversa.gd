class_name AvaliadorConversa
extends RefCounted

const NOTA_MINIMA: float = 70.0
const DICA_PADRAO: String = "Ouça a objeção com calma antes de responder. Tente outro caminho."

# Os testes trocam isto para não recarregar a cena de verdade.
static var ao_reiniciar: Callable = Callable()
## A última reprovação reiniciou a fase inteira? Só acontece com a tensão no máximo.
## Nas outras reprovações o jogador volta para antes da conversa (ponto de retorno).
static var reiniciou_fase: bool = false


# resultado = o Dictionary que o DialogoManager.iniciar() devolve.
# Devolve true se a conversa foi aprovada.
# fase: em qual fase está a conversa (0 = 1904), para concluir/reiniciar a fase certa.
static func avaliar(morador_id: String, caminho: String, resultado: Dictionary, fase: int = 0) -> bool:
	var dialogo := DialogoLoader.carregar(caminho)
	if dialogo == null:
		return false

	var analise := ValidadorGrafo.analisar(dialogo)
	if not analise["ok"]:
		push_error("Diálogo '%s' inválido: %s" % [caminho, analise["problemas"]])
		return false

	var nota := ValidadorGrafo.nota(int(resultado["pontos"]), analise["s_min"], analise["s_max"])
	var aprovado: bool = (not resultado["falhou"]) and nota >= NOTA_MINIMA
	print("[%s] S=%d nota=%.1f falhou=%s -> %s" % [
		morador_id, resultado["pontos"], nota, resultado["falhou"], "APROVADO" if aprovado else "REPROVADO"])

	reiniciou_fase = false
	if aprovado:
		GameState.concluir_npc(fase, morador_id)
		GameState.somar_satisfacao(resultado.get("satisfacao", {}))
		return true

	var dica := dialogo.dica if dialogo.dica != "" else DICA_PADRAO
	GameState.guardar_dica(morador_id, dica)
	reiniciou_fase = bool(resultado["falhou"])
	if reiniciou_fase:
		# tensão no máximo: a fase volta do começo
		GameState.reiniciar_fase(fase)
		_reiniciar_cena()
	else:
		# nota baixa: só esta conversa volta; o progresso da fase fica
		GameState.tentativas[fase] += 1
	return false


static func _reiniciar_cena() -> void:
	if ao_reiniciar.is_valid():
		ao_reiniciar.call()
		return
	var arvore := Engine.get_main_loop() as SceneTree
	SceneManager.trocar_cena(arvore.current_scene.scene_file_path, "Spawn_Inicio")
