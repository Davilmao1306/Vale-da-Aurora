extends Node
var verificacoes: int = 0
var falhas: int = 0
var eventos: Array[String] = []
func conferir(condicao: bool, descricao: String) -> void:
	verificacoes += 1
	if not condicao:
		falhas += 1
		push_error(descricao)
	else: print("OK: ", descricao)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fazenda := preload("res://scenes/main/Fazenda.tscn").instantiate()
	add_child(fazenda)
	await get_tree().process_frame
	var hud: HUD = fazenda.get_node("HUD") as HUD
	var aurora: Aurora = fazenda.get_node("Aurora") as Aurora
	var canteiro: Canteiro = fazenda.get_node("Canteiro") as Canteiro
	hud._nova()
	GerenciadorAudio.definir_silencio(false)
	GerenciadorAudio.iniciar()
	GerenciadorAudio.efeito_reproduzido.connect(func(nome: String): eventos.append(nome))
	conferir(GerenciadorAudio.musica_atual == "dia", "Trilha diurna iniciada no desktop")
	conferir(GerenciadorAudio.musicas[GerenciadorAudio.indice_musica].playing and GerenciadorAudio.musicas[GerenciadorAudio.indice_musica].stream.loop, "Música toca em loop")
	GerenciadorAudio.definir_volume("Musica", 5)
	conferir(GerenciadorAudio.volumes.Musica == 1, "Volume limitado ao máximo")
	GerenciadorAudio.definir_volume("Efeitos", 0)
	conferir(AudioServer.is_bus_mute(AudioServer.get_bus_index("Efeitos")), "Volume zero silencia canal de efeitos")
	GerenciadorAudio.definir_volume("Musica", 0.37)
	GerenciadorAudio.definir_silencio(true)
	GerenciadorAudio.salvar_preferencias()
	GerenciadorAudio.definir_volume("Musica", 0.1)
	GerenciadorAudio.definir_silencio(false)
	GerenciadorAudio.carregar_preferencias()
	conferir(is_equal_approx(GerenciadorAudio.volumes.Musica, 0.37) and GerenciadorAudio.silenciado, "Preferências persistem independentemente da fazenda")
	GerenciadorAudio.definir_silencio(false)
	GerenciadorAudio.definir_volume("Musica", 0.55)
	GerenciadorAudio.definir_volume("Efeitos", 0.7)
	GerenciadorAudio.definir_volume("Ambiente", 0.4)
	GerenciadorAudio.salvar_preferencias()
	var coord := Vector2i(18, 12)
	var alvo := canteiro.to_global(canteiro.map_to_local(coord))
	aurora.position = alvo + Vector2(0, 20)
	canteiro.interagir_com_celula(alvo, 0)
	canteiro.interagir_com_celula(alvo, 0)
	conferir(eventos.count("enxada") == 1, "Enxada só soa após ação válida")
	GerenciadorRotina.registrar_colheita(GerenciadorRotina.CULTURAS.feijao)
	conferir(eventos.has("colheita"), "Colheita dispara som próprio")
	aurora.position = GerenciadorRotina.FEIRA
	GerenciadorTempo.minutos = 480
	GerenciadorJogo.comprar("feijao")
	conferir(eventos.has("compra"), "Compra confirmada dispara efeito")
	Input.action_press("mover_direita")
	await get_tree().create_timer(0.6, true).timeout
	Input.action_release("mover_direita")
	conferir(eventos.has("passo"), "Movimentação real dispara passos")
	GerenciadorTempo.minutos = 1200
	GerenciadorTempo.horario_alterado.emit()
	conferir(GerenciadorAudio.musica_atual == "noite", "Anoitecer troca a trilha")
	GerenciadorClima.clima_atual = GerenciadorClima.TipoClima.CHUVOSO
	GerenciadorClima.clima_alterado.emit(GerenciadorClima.clima_atual)
	conferir(GerenciadorAudio.ambiente_atual == "chuva" and GerenciadorAudio.ambiente.playing, "Chuva troca a paisagem sonora")
	var captura := AudioEffectCapture.new()
	captura.buffer_length = 2
	AudioServer.add_bus_effect(0, captura)
	await get_tree().create_timer(1.5, true).timeout
	var quadros := captura.get_frames_available()
	var pico: float = 0
	var energia: float = 0
	if quadros > 0:
		var dados := captura.get_buffer(quadros)
		for quadro in dados:
			pico = maxf(pico, maxf(absf(quadro.x), absf(quadro.y)))
			energia += quadro.length_squared()
	conferir(quadros > 0 and energia > 0.001, "Mixer da Godot produz áudio não silencioso")
	conferir(pico < 1.0, "Mixagem capturada não satura")
	hud._audio_menu()
	conferir(hud.tela_atual == "audio" and get_tree().paused, "Menu de som acessível com jogo pausado")
	GerenciadorAudio.definir_volume("Ambiente", 0.23)
	hud._fechar()
	GerenciadorAudio.definir_volume("Ambiente", 0.1)
	GerenciadorAudio.carregar_preferencias()
	conferir(is_equal_approx(GerenciadorAudio.volumes.Ambiente, 0.23), "Sair do menu também guarda os ajustes")
	print("ÁUDIO: %d verificações, %d falhas, pico %.3f" % [verificacoes, falhas, pico])
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	GerenciadorAudio.parar()
	await get_tree().create_timer(0.15, true).timeout
	get_tree().quit(1 if falhas else 0)
