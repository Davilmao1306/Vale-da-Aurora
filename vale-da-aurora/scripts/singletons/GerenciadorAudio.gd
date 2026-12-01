extends Node
## Trilhas e efeitos originais. Preferências de áudio independentes do progresso da fazenda.
signal preferencias_alteradas
signal efeito_reproduzido(nome: String)
const CONFIGURACAO := "user://audio.cfg"
const EFEITOS := {
	"menu": preload("res://assets/audio/menu.wav"),
	"escolha": preload("res://assets/audio/escolha.wav"),
	"enxada": preload("res://assets/audio/enxada.wav"),
	"regador": preload("res://assets/audio/regador.wav"),
	"sementes": preload("res://assets/audio/sementes.wav"),
	"colheita": preload("res://assets/audio/colheita.wav"),
	"compra": preload("res://assets/audio/compra.wav"),
	"expedicao": preload("res://assets/audio/expedicao.wav"),
	"comer": preload("res://assets/audio/comer.wav"),
	"dialogo": preload("res://assets/audio/dialogo.wav"),
	"dormir": preload("res://assets/audio/dormir.wav"),
	"amanhecer": preload("res://assets/audio/amanhecer.wav"),
	"conquista": preload("res://assets/audio/conquista.wav"),
	"passo": preload("res://assets/audio/passo.wav")
}
const TRILHAS := {
	"dia": preload("res://assets/audio/trilha_dia.ogg"),
	"noite": preload("res://assets/audio/trilha_noite.ogg")
}
const AMBIENTES := {
	"campo": preload("res://assets/audio/ambiente_campo.ogg"),
	"noite": preload("res://assets/audio/ambiente_noite.ogg"),
	"chuva": preload("res://assets/audio/ambiente_chuva.ogg")
}
var volumes: Dictionary = {"Musica": 0.55, "Efeitos": 0.7, "Ambiente": 0.4}
var silenciado: bool = false
var ativo: bool = false
var saindo: bool = false
var musicas: Array[AudioStreamPlayer] = []
var ganhos: Array[float] = [0.0, 0.0]
var vozes: Array[AudioStreamPlayer] = []
var ambiente: AudioStreamPlayer
var musica_atual: String = ""
var ambiente_atual: String = ""
var indice_musica: int = 0
var intervalo_passos: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nome in volumes:
		if AudioServer.get_bus_index(nome) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nome)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	AudioServer.set_bus_volume_db(0, -3.0)
	carregar_preferencias()
	for i in range(2):
		var reprodutor := AudioStreamPlayer.new()
		reprodutor.bus = "Musica"
		reprodutor.volume_db = -60
		add_child(reprodutor)
		musicas.append(reprodutor)
	ambiente = AudioStreamPlayer.new()
	ambiente.bus = "Ambiente"
	add_child(ambiente)
	for i in range(8):
		var voz := AudioStreamPlayer.new()
		voz.bus = "Efeitos"
		add_child(voz)
		vozes.append(voz)
	GerenciadorRotina.evento_sonoro.connect(tocar)
	GerenciadorJogo.evento_sonoro.connect(tocar)
	GerenciadorJogo.objetivo_concluido.connect(func(): tocar("conquista"))
	GerenciadorRotina.resumo_noturno.connect(func(_dados: Dictionary): tocar("amanhecer"))
	GerenciadorTempo.horario_alterado.connect(_atualizar_ambiente)
	GerenciadorClima.clima_alterado.connect(func(_clima: int): _atualizar_ambiente())
	if not OS.has_feature("web"):
		get_tree().auto_accept_quit = false
		get_window().close_requested.connect(sair_do_jogo)
		iniciar()

func _input(evento: InputEvent) -> void:
	if not ativo and ((evento is InputEventMouseButton or evento is InputEventKey or evento is InputEventJoypadButton) and evento.is_pressed()):
		iniciar()

func iniciar() -> void:
	if ativo: return
	ativo = true
	_atualizar_ambiente()

func tocar(nome: String) -> void:
	if not ativo or not EFEITOS.has(nome): return
	for voz in vozes:
		if not voz.playing:
			voz.stream = EFEITOS[nome]
			voz.volume_db = -13 if nome == "passo" else 0
			voz.pitch_scale = randf_range(0.93, 1.07) if nome in ["passo", "enxada", "regador", "sementes"] else 1.0
			voz.play()
			efeito_reproduzido.emit(nome)
			return

func _atualizar_ambiente() -> void:
	if not ativo: return
	var noite: bool = GerenciadorTempo.minutos >= 1140
	var trilha: String = "noite" if noite else "dia"
	if musica_atual != trilha:
		musica_atual = trilha
		indice_musica = 1 - indice_musica
		musicas[indice_musica].stream = TRILHAS[trilha]
		(musicas[indice_musica].stream as AudioStreamOggVorbis).loop = true
		ganhos[indice_musica] = 0
		musicas[indice_musica].volume_db = -60
		musicas[indice_musica].play()
	var paisagem: String = "chuva" if GerenciadorClima.clima_atual == GerenciadorClima.TipoClima.CHUVOSO else ("noite" if noite else "campo")
	if ambiente_atual != paisagem:
		ambiente_atual = paisagem
		ambiente.stream = AMBIENTES[paisagem]
		(ambiente.stream as AudioStreamOggVorbis).loop = true
		ambiente.play()

func _process(delta: float) -> void:
	if not ativo: return
	var pausado: bool = get_tree().paused
	for i in range(2):
		var alvo: float = (0.65 if pausado else 1.0) if i == indice_musica else 0.0
		ganhos[i] = move_toward(ganhos[i], alvo, delta * 0.75)
		musicas[i].volume_db = linear_to_db(maxf(0.001, ganhos[i]))
		if i != indice_musica and ganhos[i] == 0 and musicas[i].playing:
			musicas[i].stop()
	ambiente.volume_db = -8 if pausado else 0
	if pausado or not GerenciadorJogo.em_jogo:
		intervalo_passos = 0
		return
	var aurora: Aurora = get_tree().get_first_node_in_group("aurora") as Aurora
	if aurora and aurora.velocity.length() > 10:
		intervalo_passos -= delta
		if intervalo_passos <= 0:
			tocar("passo")
			intervalo_passos = 0.33
	else:
		intervalo_passos = 0

func definir_volume(canal: String, valor: float) -> void:
	if not volumes.has(canal): return
	volumes[canal] = clampf(valor, 0, 1)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(canal), linear_to_db(maxf(0.0001, volumes[canal])))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(canal), volumes[canal] == 0)
	preferencias_alteradas.emit()

func definir_silencio(valor: bool) -> void:
	silenciado = valor
	AudioServer.set_bus_mute(0, valor)
	preferencias_alteradas.emit()

func salvar_preferencias() -> void:
	var arquivo := ConfigFile.new()
	for canal in volumes: arquivo.set_value("volumes", canal, volumes[canal])
	arquivo.set_value("geral", "silenciado", silenciado)
	arquivo.save(CONFIGURACAO)

func carregar_preferencias() -> void:
	var arquivo := ConfigFile.new()
	arquivo.load(CONFIGURACAO)
	for canal in volumes:
		definir_volume(canal, float(arquivo.get_value("volumes", canal, volumes[canal])))
	definir_silencio(bool(arquivo.get_value("geral", "silenciado", false)))

func parar() -> void:
	ativo = false
	for reprodutor in musicas:
		reprodutor.stop()
		reprodutor.stream = null
	for voz in vozes:
		voz.stop()
		voz.stream = null
	if ambiente:
		ambiente.stop()
		ambiente.stream = null

func _exit_tree() -> void:
	parar()

func sair_do_jogo() -> void:
	if saindo: return
	saindo = true
	if GerenciadorJogo.em_jogo: GerenciadorJogo.salvar()
	salvar_preferencias()
	parar()
	await get_tree().create_timer(0.2, true).timeout
	get_tree().quit()
