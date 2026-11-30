extends Node
## [F5] Configurações do jogador (autoload "Config").
## Guarda em user://configuracoes.cfg e aplica tudo assim que o jogo abre.

const CAMINHO: String = "user://configuracoes.cfg"

var volume: int = 80          # 0 a 100 (volume geral, barramento Master)
var volume_musica: int = 100  # [P4] 0 a 100, barramento Musica
var volume_efeitos: int = 100  # [P4] 0 a 100, barramento Efeitos
var tela_cheia: bool = false
var relogio_ligado: bool = true  # [N3] desligado: a fase 1982 não reinicia por tempo


func _ready() -> void:
	carregar()
	aplicar()


func carregar() -> void:
	var arquivo := ConfigFile.new()
	if arquivo.load(CAMINHO) != OK:
		return  # primeira vez abrindo o jogo: fica com os valores padrão
	volume = clampi(int(arquivo.get_value("audio", "volume", volume)), 0, 100)
	volume_musica = clampi(int(arquivo.get_value("audio", "musica", volume_musica)), 0, 100)
	volume_efeitos = clampi(int(arquivo.get_value("audio", "efeitos", volume_efeitos)), 0, 100)
	tela_cheia = bool(arquivo.get_value("video", "tela_cheia", tela_cheia))
	relogio_ligado = bool(arquivo.get_value("jogo", "relogio_ligado", relogio_ligado))


func salvar() -> void:
	var arquivo := ConfigFile.new()
	arquivo.set_value("audio", "volume", volume)
	arquivo.set_value("audio", "musica", volume_musica)
	arquivo.set_value("audio", "efeitos", volume_efeitos)
	arquivo.set_value("video", "tela_cheia", tela_cheia)
	arquivo.set_value("jogo", "relogio_ligado", relogio_ligado)
	arquivo.save(CAMINHO)


func aplicar() -> void:
	definir_volume(volume)
	definir_volume_musica(volume_musica)
	definir_volume_efeitos(volume_efeitos)
	definir_tela_cheia(tela_cheia)


func definir_volume(valor: int) -> void:
	volume = clampi(valor, 0, 100)
	_aplicar_bus("Master", volume)


func definir_volume_musica(valor: int) -> void:
	volume_musica = clampi(valor, 0, 100)
	_aplicar_bus("Musica", volume_musica)


func definir_volume_efeitos(valor: int) -> void:
	volume_efeitos = clampi(valor, 0, 100)
	_aplicar_bus("Efeitos", volume_efeitos)


func _aplicar_bus(nome: String, valor: int) -> void:
	var bus := AudioServer.get_bus_index(nome)
	if bus == -1:
		return
	AudioServer.set_bus_mute(bus, valor == 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(valor / 100.0))


func definir_tela_cheia(ligada: bool) -> void:
	tela_cheia = ligada
	if ligada:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
