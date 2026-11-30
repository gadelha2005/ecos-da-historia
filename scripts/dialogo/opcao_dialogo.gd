class_name OpcaoDialogo
extends Resource

enum Tipo { EMPATIA, FATO, AUTORIDADE, PROVAS }

@export var texto: String = ""
@export var tipo: Tipo = Tipo.EMPATIA
@export var peso: int = 0            # pontos que a opção soma na nota S
@export var tensao_delta: int = 0    # quanto a tensão sobe (+) ou desce (-)
@export var destino: String = ""     # id do próximo nó; vazio = termina
@export var exige_prova: String = "" # id da prova necessária (vazio = nenhuma)
@export var satisfacao: Dictionary = {}
@export var confianca_lados: Dictionary = {} # [L2] 1979: quanto a opção muda cada lado, ex.: {"comunidade": 5} # [L0] 1973: quanto a opção muda cada grupo, ex.: {"renda": 20}
@export var tempo: int = 0 # [N3] 1982: quanto tempo do dia a resposta gasta (1 = persuadiu bem, 2 ou 3 = errou)
