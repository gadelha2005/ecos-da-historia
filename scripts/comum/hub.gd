extends CenaJogavel
## Hub: laboratório de Computação da Unifor em 2026.
## [D2] blockout · [K12] liga o filtro de cor às 4 zonas (os portais, a porta, o HUD,
## o terminal e o HubEventos ficam montados no hub.tscn).

const LIMITES_MAPA: Rect2i = Rect2i(0, 0, 480, 288)  # 30 x 18 tiles de 16 px
## Na mesma ordem das fases: 0 = 1904 Saúde, 1 = 1973 Cultura, 2 = 1979 Natureza, 3 = 1982 Educação.
const ZONAS: Array[String] = ["Zonas/Zona_Saude", "Zonas/Zona_Cultura", "Zonas/Zona_Natureza", "Zonas/Zona_Educacao"]

@export var filtro_cor: FiltroCor


func _ready() -> void:
	super._ready()
	jogador.definir_limites(LIMITES_MAPA)
	if filtro_cor:
		for fase in ZONAS.size():
			var zona := get_node(ZONAS[fase]) as ColorRect
			filtro_cor.definir_zona(fase, Rect2(zona.global_position, zona.size))


## [P1] N5.1: quando a porta de saída abre, o laboratório inteiro ganha cor. A arte do hub é
## desenhada em tons de cinza (o laboratório "sem cor" do N0.3), então cada objeto recebe um
## tom por cima (modulate) até ficar colorido. Use com await.
const TONS_LABORATORIO: Dictionary = {
	"Chao": Color(1.08, 1.0, 0.86),
	"Objetos": Color(0.92, 0.98, 1.12),
	"VasoPalmeira1": Color(0.7, 1.3, 0.72), "VasoPalmeira2": Color(0.7, 1.3, 0.72),
	"VasoAgave": Color(0.78, 1.25, 0.85), "VasoEscuro": Color(0.85, 1.2, 0.75),
	"VasoFlor1": Color(1.3, 0.85, 1.05), "VasoFlor2": Color(1.3, 1.1, 0.7),
	"BancadaA": Color(0.85, 0.98, 1.25), "BancadaB": Color(0.85, 0.98, 1.25),
	"Estante2": Color(1.22, 1.02, 0.78), "Estante3": Color(1.22, 1.02, 0.78),
	"ArmarioEdu": Color(1.2, 1.05, 0.8),
	"ServidorEsq": Color(0.82, 0.95, 1.25), "ServidorDir": Color(0.82, 0.95, 1.25),
	"ServidorEdu": Color(0.82, 0.95, 1.25), "Dispensador": Color(0.9, 1.05, 1.2),
	"MaquinaDoTempo": Color(1.0, 0.92, 1.25),
}


func colorir_laboratorio(duracao: float = 1.5) -> void:
	var tw := create_tween().set_parallel(true)
	var algum := false
	for nome in TONS_LABORATORIO:
		var no := get_node_or_null(NodePath(nome)) as CanvasItem
		if no:
			tw.tween_property(no, "modulate", TONS_LABORATORIO[nome], duracao).set_trans(Tween.TRANS_SINE)
			algum = true
	if algum:
		await tw.finished
	else:
		tw.kill()
