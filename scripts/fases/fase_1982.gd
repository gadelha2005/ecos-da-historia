extends CenaJogavel
## Fase 1982: o material perdido da Escola Yolanda Queiroz (Capítulo 4 da Narrativa).
## [N1] mapa em trechos · [N10] montagem: 8 estranhos sem ordem fixa (N4/N5), grafo de
## favores com Dijkstra (N2), relógio de 24 unidades (N3), itens de troca (N6) e a
## abertura da escola com a Chave da Educação (N9).
## Tempo: entrar num trecho novo do mapa custa 1; conversa custa 1 (bem feita) a 3;
## favor pode custar mais (ex.: carregar tijolos). Com 4 dos 5 itens, o Professor abre a escola.
## Se o dia acaba antes (N4.R), o dia volta ao último ponto de retorno (logo depois de um
## favor) de onde ainda dá para juntar os itens a tempo. Se nenhum servir, o dia recomeça.

const LIMITES_MAPA: Rect2i = Rect2i(0, 0, 640, 400)
const CENA_FASE: String = "res://scenes/fases/fase_1982.tscn"

const FALA_INTRO: Array[String] = [
	"O portal dourado nos trouxe para 1982, num terreno em obras dentro do campus da Unifor.",
	"Tijolo, poeira e céu aberto. Ali na frente está a Escola Yolanda Queiroz: abre amanhã, 2 de junho.",
	"Mas alguma coisa deu errado. Fale com o Professor, no portão da escola.",
]
const AVISOS: Dictionary = {
	12: "Metade da tarde já passou. Pense em quem ainda falta procurar.",
	18: "A tarde está acabando. Talvez seja hora de desistir de um caminho que não vale a pena.",
}

static var _intro_mostrada: bool = false
static var _dica_reinicio: String = ""

@export var hud: HudDialogo
@export var relogio: HudRelogio
@export var professor: ProfessorEscola
@export var fim: FimFase1982
@export var agenda: AgendaEventos

var grafo: GrafoFavores
var trecho_atual: String = ""
var _avisos_pendentes: Array[String] = []
var _dia_acabou: bool = false
var _encerrando: bool = false


func _ready() -> void:
	super._ready()
	jogador.definir_limites(LIMITES_MAPA)
	grafo = GrafoFavores.carregar()

	DialogoManager.tensao_inicial = 0
	DialogoManager.tensao_mudou.connect(hud.definir_tensao)
	DialogoManager.confianca_mudou.connect(hud.definir_confianca)

	for no in get_tree().get_nodes_in_group("moradores"):
		if no is Estranho:
			no.grafo = grafo
			no.gastou_tempo.connect(gastar)
			no.favor_feito.connect(func(_id: String) -> void: relogio.atualizar())
			no.atualizar_indicador()
	professor.grafo = grafo
	if not GameState.estranhos_1982.is_empty():
		professor.apresentou = true  # voltou a um ponto de retorno: o Professor já explicou tudo
	professor.escola_pronta.connect(_abrir_escola)
	professor.atualizar_indicador()
	relogio.grafo = grafo
	relogio.atualizar()

	var gasto := int(grafo.dados.get("tempo_total", GameState.TEMPO_1982)) - GameState.tempo_restante
	for marco in AVISOS:
		if marco > gasto:
			agenda.agendar(marco, "aviso_%d" % marco, _avisar.bind(str(AVISOS[marco])))
	agenda.avancar(gasto)

	for area in get_node("Trechos").get_children():
		if area is Area2D:
			area.body_entered.connect(_on_trecho.bind(str(area.name).trim_prefix("Trecho_")))

	_abertura.call_deferred()


## [N3] Desconta tempo do dia. O fim do dia é conferido quando o jogador fica livre.
func gastar(quantidade: int) -> void:
	if quantidade <= 0 or _encerrando:
		return
	GameState.tempo_restante = maxi(0, GameState.tempo_restante - quantidade)
	agenda.avancar(quantidade)
	relogio.atualizar()
	if GameState.tempo_restante <= 0 and Config.relogio_ligado:
		_dia_acabou = true


func _on_favor_feito(id: String) -> void:
	relogio.atualizar()
	GameState.guardar_ponto_1982(id)


func _on_trecho(corpo: Node2D, trecho: String) -> void:
	if not corpo.is_in_group("jogador") or trecho == trecho_atual:
		return
	if trecho_atual != "":
		gastar(1)  # caminhar até outro trecho do mapa
	trecho_atual = trecho


func _avisar(texto: String) -> void:
	_avisos_pendentes.append(texto)


func _process(_delta: float) -> void:
	if _encerrando or not jogador.pode_mover:
		return
	var mensagem := get_node_or_null("/root/Mensagem")
	if mensagem and mensagem.esta_aberta():
		return
	if _dia_acabou:
		_fim_do_dia()
	elif not _avisos_pendentes.is_empty() and mensagem:
		Audio.tocar_efeito("relogio")
		mensagem.eco([_avisos_pendentes.pop_front()])


func _abertura() -> void:
	var mensagem := get_node_or_null("/root/Mensagem")
	if mensagem == null:
		return
	jogador.pode_mover = false
	if not _intro_mostrada:
		_intro_mostrada = true
		await mensagem.eco(FALA_INTRO)
	elif _dica_reinicio != "":
		await mensagem.eco(["Vamos tentar de novo, agora sabendo quem está onde e o que cada um pede.", _dica_reinicio])
		_dica_reinicio = ""
	if is_instance_valid(jogador):
		jogador.pode_mover = true


## [N4.R] O relógio estourou. Com 4 itens a escola abre mesmo assim; senão, volta ao
## último ponto de retorno que ainda dá certo (ou ao começo do dia, se nenhum der).
func _fim_do_dia() -> void:
	_dia_acabou = false
	if GameState.itens_escola.size() >= int(grafo.dados.get("meta_itens", 4)):
		_abrir_escola()
		return
	_encerrando = true
	jogador.pode_mover = false
	var mensagem := get_node_or_null("/root/Mensagem")
	if mensagem:
		await mensagem.mostrar(["O sol se pôs e o material não chegou. A inauguração vai ter que ser adiada..."], Morador.nome_de("professor_escola"))
	var dica := str(grafo.dados.get("dicas", {}).get("tempo", ""))
	var ponto := ponto_de_retorno()
	if ponto >= 0:
		var depois_de := Morador.nome_de(str(GameState.pontos_retorno_1982[ponto]["motivo"]))
		GameState.voltar_ponto_1982(ponto)
		_dica_reinicio = "Voltei o relógio para logo depois do favor de %s. Os itens que você já tinha continuam com você. %s" % [depois_de, dica]
	else:
		_dica_reinicio = dica
		GameState.reiniciar_fase(GameState.FASE_1982)
	SceneManager.trocar_cena(CENA_FASE, "Spawn_Inicio")


## Índice do último ponto de retorno de onde ainda dá para juntar os itens no tempo que
## sobrava (Dijkstra do grafo de favores, saindo da escola), ou -1 se nenhum servir.
func ponto_de_retorno() -> int:
	var meta := int(grafo.dados.get("meta_itens", 4))
	for i in range(GameState.pontos_retorno_1982.size() - 1, -1, -1):
		var ponto: Dictionary = GameState.pontos_retorno_1982[i]
		var feitos: Array = []
		for id in ponto["estranhos_1982"]:
			if int(ponto["estranhos_1982"][id]) == Estranho.FEITO:
				feitos.append(id)
		var rota := grafo.rota_mais_rapida(meta, grafo.mascara_de(feitos))
		if rota["custo"] >= 0 and rota["custo"] <= int(ponto["tempo_restante"]):
			return i
	return -1


## [N9] Com 4 ou mais itens, os portões abrem.
func _abrir_escola() -> void:
	if _encerrando:
		return
	_encerrando = true
	jogador.pode_mover = false
	GameState.pontuacao[GameState.FASE_1982] = 100.0 * GameState.itens_escola.size() / 5.0
	fim.concluir()


func _exit_tree() -> void:
	DialogoManager.tensao_inicial = 0
