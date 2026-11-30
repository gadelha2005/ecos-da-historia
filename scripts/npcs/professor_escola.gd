class_name ProfessorEscola
extends Morador
## [N4.2/N9] O Professor, no portão da escola. Na primeira conversa explica o problema
## (o material sumiu, faltam 5 coisas). Depois diz quanto já chegou. Com 4 itens ou mais,
## emite escola_pronta e a fase abre os portões (N4.6).

signal escola_pronta

const FALA_INTRO: Array[String] = [
	"Você veio ajudar? Que bom. Amanhã, 2 de junho, esta escola abre para as crianças dos bairros vizinhos. De graça.",
	"Mas a entrega do material se perdeu: as caixas ficaram em lugares errados pelo caminho.",
	"Faltam cinco coisas: as caixas de livros, o quadro-negro, as carteiras, o mapa-múndi e os uniformes.",
	"Não temos dinheiro nem tempo para comprar tudo de novo. Pergunte a quem viu. Com quatro delas, a gente já abre.",
]

var grafo: GrafoFavores
var apresentou: bool = false


func e_a_vez() -> bool:
	return not apresentou or GameState.itens_escola.size() >= _meta()


func ja_concluido() -> bool:
	return false


func _meta() -> int:
	return int(grafo.dados.get("meta_itens", 4)) if grafo else 4


func interagir(jogador: Player) -> void:
	if _conversando:
		return
	_conversando = true
	jogador.pode_mover = false
	var nome := nome_de(morador_id)

	if GameState.itens_escola.size() >= _meta():
		await _mostrar(["%d de 5! Com isso a escola abre amanhã. Vamos arrumar as salas." % GameState.itens_escola.size()], nome)
		_conversando = false
		escola_pronta.emit()
		return  # quem devolve o movimento é a fase

	if not apresentou:
		apresentou = true
		await _mostrar(FALA_INTRO, nome)
		await _eco(["Oito estranhos andam por aqui. Ninguém deve nada a ninguém: cada um precisa ser convencido.", "Andar de um trecho a outro, conversar e fazer favor gastam tempo. Fique de olho no relógio."])
	else:
		var faltam: Array[String] = []
		for item in grafo.itens_escola():
			if not item in GameState.itens_escola:
				faltam.append(grafo.nome_item(item))
		await _mostrar(["Já chegaram %d de 5. Ainda faltam: %s." % [GameState.itens_escola.size(), ", ".join(faltam)]], nome)

	get_tree().call_group("moradores", "atualizar_indicador")
	_conversando = false
	if is_instance_valid(jogador):
		jogador.pode_mover = true
