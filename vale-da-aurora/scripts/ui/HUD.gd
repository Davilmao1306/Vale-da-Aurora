class_name HUD
extends CanvasLayer
var raiz: Control
var status: Label
var objetivo: Label
var aviso: Label
var sementes: Label
var ferramentas: Array[Button] = []
var camada_modal: ColorRect
var caixa: VBoxContainer
var conteudo: VBoxContainer
var painel: PanelContainer
var tela_atual: String = ""
var tempo_aviso: float = 7.0
var mensagem: String = "Prepare o solo, plante, regue e descanse. Sua jornada começa aqui."
var aurora: Aurora
var fonte_titulo: FontFile
var estilo_normal: StyleBoxTexture
var estilo_ativo: StyleBoxTexture

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	aurora = get_tree().get_first_node_in_group("aurora") as Aurora
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	var tema := Theme.new()
	var fonte := load("res://assets/ui/Atkinson-Regular.ttf") as FontFile
	fonte.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	fonte.hinting = TextServer.HINTING_LIGHT
	fonte_titulo = load("res://assets/ui/Atkinson-Bold.ttf") as FontFile
	tema.default_font = fonte
	tema.default_font_size = 14
	estilo_normal = _estilo("botao", 5)
	estilo_ativo = _estilo("ativo", 5)
	tema.set_stylebox("panel", "PanelContainer", _estilo("painel", 9))
	tema.set_stylebox("normal", "Button", estilo_normal)
	tema.set_stylebox("hover", "Button", _estilo("realce", 5))
	tema.set_stylebox("pressed", "Button", estilo_ativo)
	var foco := StyleBoxFlat.new()
	foco.bg_color = Color.TRANSPARENT
	foco.border_color = Color("8e4c2d")
	foco.set_border_width_all(1)
	tema.set_stylebox("focus", "Button", foco)
	for tipo in ["Label", "Button"]:
		tema.set_color("font_color", tipo, Color("392619"))
	for estado in ["hover", "focus", "pressed"]:
		tema.set_color("font_" + estado + "_color", "Button", Color("5b3024"))
	tema.set_color("font_disabled_color", "Button", Color("715945"))
	raiz.theme = tema
	var topo := _painel(raiz, Vector2(8, 8), Vector2(624, 60))
	var coluna := VBoxContainer.new()
	topo.add_child(coluna)
	status = _rotulo(coluna, "", 12)
	objetivo = _rotulo(coluna, "", 10)
	var barra := _painel(raiz, Vector2(8, -82), Vector2(624, 74))
	barra.anchor_top = 1
	barra.anchor_bottom = 1
	var rodape := VBoxContainer.new()
	barra.add_child(rodape)
	var linha := HBoxContainer.new()
	rodape.add_child(linha)
	for i in range(4):
		var indice := i
		var botao := _botao(linha, ["1 Enxada", "2 Regador", "3 Sementes", "4 Adubo"][i], func():
			if indice == 3 and aurora.ferramenta_atual == Aurora.Ferramenta.ADUBO:
				GerenciadorRotina.alternar_adubo()
			elif indice == 2 and aurora.ferramenta_atual == Aurora.Ferramenta.SEMENTES:
				aurora.alternar_proxima_semente()
			else:
				aurora.selecionar_ferramenta(indice))
		botao.icon = load("res://assets/ui/" + ["enxada", "regador", "sementes", "sementes"][i] + ".png")
		ferramentas.append(botao)
	_botao(linha, "T Casa", _descansar)
	_botao(linha, "E Bolsa", _inventario)
	_botao(linha, "Esc", _pausa)
	sementes = _rotulo(rodape, "", 10)
	aviso = Label.new()
	aviso.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	aviso.offset_left = 8
	aviso.offset_right = -8
	aviso.offset_top = 74
	aviso.offset_bottom = 120
	aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo_aviso := StyleBoxFlat.new()
	fundo_aviso.bg_color = Color(0.10, 0.18, 0.12, 0.92)
	fundo_aviso.content_margin_top = 4
	fundo_aviso.content_margin_bottom = 4
	fundo_aviso.content_margin_left = 8
	fundo_aviso.content_margin_right = 8
	aviso.add_theme_stylebox_override("normal", fundo_aviso)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 13)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.add_theme_color_override("font_color", Color("fff1c8"))
	aviso.add_theme_color_override("font_shadow_color", Color("273d32"))
	aviso.add_theme_constant_override("shadow_offset_x", 1)
	aviso.add_theme_constant_override("shadow_offset_y", 1)
	raiz.add_child(aviso)
	camada_modal = ColorRect.new()
	camada_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada_modal.color = Color(0.15, 0.13, 0.07, 0.45)
	raiz.add_child(camada_modal)
	painel = PanelContainer.new()
	painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	painel.offset_left = -252
	painel.offset_right = 252
	painel.offset_top = -156
	painel.offset_bottom = 156
	camada_modal.add_child(painel)
	caixa = VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 7)
	painel.add_child(caixa)
	aurora.ferramenta_alterada.connect(func(_f: int, _q: int): _atualizar())
	aurora.dinheiro_alterado.connect(func(_v: float): _atualizar())
	GerenciadorJogo.estado_alterado.connect(_atualizar)
	GerenciadorJogo.aviso_emitido.connect(func(texto: String): mensagem = texto; tempo_aviso = 7; _atualizar())
	GerenciadorJogo.objetivo_concluido.connect(func():
		if not GerenciadorRotina.encerrando: call_deferred("_vitoria"))
	GerenciadorRotina.resumo_noturno.connect(_resumo)
	GerenciadorTempo.horario_alterado.connect(_atualizar)
	GerenciadorTempo.dia_passou.connect(func(_dia: int): _atualizar())
	_titulo()
	_atualizar()

func _estilo(nome: String, margem: int) -> StyleBoxTexture:
	var estilo := StyleBoxTexture.new()
	estilo.texture = load("res://assets/ui/" + nome + ".png")
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		estilo.set_texture_margin(lado, 8)
		estilo.set_content_margin(lado, margem)
	return estilo

func _painel(pai: Node, posicao: Vector2, tamanho: Vector2) -> PanelContainer:
	var novo := PanelContainer.new()
	pai.add_child(novo)
	novo.position = posicao
	novo.size = tamanho
	return novo

func _rotulo(pai: Node, texto: String, tamanho: int = 12) -> Label:
	var novo := Label.new()
	novo.text = texto
	novo.add_theme_font_size_override("font_size", clampi(tamanho, 13, 24))
	if tamanho >= 20: novo.add_theme_font_override("font", fonte_titulo)
	novo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pai.add_child(novo)
	return novo

func _botao(pai: Node, texto: String, acao: Callable) -> Button:
	var novo := Button.new()
	novo.text = texto
	novo.add_theme_font_size_override("font_size", 13)
	novo.pressed.connect(func(): GerenciadorAudio.iniciar(); GerenciadorAudio.tocar("menu"))
	novo.pressed.connect(acao)
	pai.add_child(novo)
	return novo

func _abrir(nome: String, titulo: String, descricao: String) -> void:
	if tela_atual == "audio" and nome != "audio": GerenciadorAudio.salvar_preferencias()
	tela_atual = nome
	get_tree().paused = true
	camada_modal.show()
	for filho in caixa.get_children():
		caixa.remove_child(filho)
		filho.queue_free()
	_rotulo(caixa, titulo, 24)
	_rotulo(caixa, descricao, 12)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.follow_focus = true
	caixa.add_child(rolagem)
	conteudo = VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_theme_constant_override("separation", 5)
	rolagem.add_child(conteudo)

func _focar() -> void:
	var botoes := conteudo.find_children("*", "Button", true, false)
	for botao in botoes:
		if not botao.disabled:
			botao.grab_focus()
			break

func _fechar() -> void:
	if tela_atual == "audio": GerenciadorAudio.salvar_preferencias()
	camada_modal.hide()
	tela_atual = ""
	get_tree().paused = false
	get_viewport().gui_release_focus()
	_atualizar()

func _titulo() -> void:
	GerenciadorJogo.em_jogo = false
	_abrir("titulo", "VALE DA AURORA", "Um recomeço no semiárido baiano.
Cultive alimentos, preserve a água e fortaleça a agricultura familiar.")
	_rotulo(conteudo, "Sua meta: 12 colheitas, R$ 100 de resultado e uma cisterna ampliada.
Sem prazo: descubra seu ritmo e aprenda com cada estação.", 12)
	if not GerenciadorJogo.ler_salvo().is_empty():
		_botao(conteudo, "Continuar jornada", func():
			if GerenciadorJogo.carregar(): _fechar())
	_botao(conteudo, "Nova jornada", _confirmar_nova)
	_botao(conteudo, "Como jogar", _ajuda)
	_botao(conteudo, "Caderno educativo", _caderno)
	_botao(conteudo, "Som e música", _audio_menu)
	if not OS.has_feature("web"):
		_botao(conteudo, "Sair do jogo", GerenciadorAudio.sair_do_jogo)
	_rotulo(conteudo, "Uma pequena roça. Um grande recomeço. • Semiárido baiano", 10)
	_focar()

func _confirmar_nova() -> void:
	if not GerenciadorJogo.ler_salvo().is_empty():
		_abrir("nova", "Começar de novo?", "Uma nova jornada substituirá o progresso salvo neste dispositivo.")
		_botao(conteudo, "Manter minha jornada", _titulo)
		_botao(conteudo, "Substituir e começar", _nova)
		_focar()
	else:
		_nova()

func _nova() -> void:
	GerenciadorJogo.nova_jornada()
	_fechar()
	tempo_aviso = 9
	mensagem = "Busque água na cisterna [X]. Use E para a bolsa e Q para aprender."
	_atualizar()

func _pausa() -> void:
	_abrir("pausa", "Um respiro na roça", "O tempo está pausado. Seu progresso é salvo ao dormir e ao comprar.")
	_botao(conteudo, "Voltar à fazenda", _fechar)
	_botao(conteudo, "Salvar agora", func():
		if GerenciadorJogo.salvar(): GerenciadorJogo.avisar("Jornada salva neste dispositivo.")
		_fechar())
	_botao(conteudo, "Como jogar e objetivos", _ajuda)
	_botao(conteudo, "Caderno educativo (Q)", _caderno)
	_botao(conteudo, "Organizar caixas móveis", func():
		for objeto in get_tree().get_nodes_in_group("objetos_moveis"): objeto.reiniciar()
		_fechar())
	_botao(conteudo, "Som e música", _audio_menu)
	_botao(conteudo, "Voltar ao início", func(): GerenciadorJogo.salvar(); _titulo())
	if not OS.has_feature("web"):
		_botao(conteudo, "Salvar e sair do jogo", GerenciadorAudio.sair_do_jogo)
	_focar()

func _ajuda() -> void:
	_abrir("ajuda", "Uma rotina na roça", "WASD / setas: andar • Clique/C: ferramenta • X: interagir • E: bolsa")
	_rotulo(conteudo, "Manhã: busque água na cisterna com X. Depois, use 1 para arar, 3 para plantar e 2 para regar.\nColha com clique/C ou X: a produção fica na bolsa, sem venda imediata.\nLeve à caixa de expedição ao lado da casa, [X], e envie sua produção.\nO dinheiro chega durante a noite. Você pode retirar os itens antes de dormir.\nFeira: vá à barraca, [X], entre 08:00 e 18:00. Rapadura recupera 30 de energia.\nCasa: volte à porta e pressione [T] ou [X] para dormir e salvar.\nO relógio vai de 06:00 a 02:00. Menus pausam o tempo. Às 02:00 há desmaio,\ncom taxa de resgate de 10% (máx. R$20) e energia reduzida no dia seguinte.\nFeijão: 4 dias irrigados, depois rebrota em 2. Mandioca: 8 dias. Milho: 6.\nChuva dispensa rega. O regador carrega 12 L; abasteça na cisterna. Use 4 para adubar e Q para estudar.\nConverse com Dona Lúcia a cada dia e entregue a encomenda de 3 feijões.\nA cada 10 colheitas, o nível de cultivo sobe e o esforço começa a diminuir.", 11)
	_rotulo(conteudo, "Controle: analógico/D-pad, X/□ ferramenta, A/✕ interagir, LB/RB ferramentas,\nY/△ sementes, L3 adubo, Start bolsa, Back menu, R3 dormir em casa. Caderno pelo menu. Números e ciclos simplificados.", 10)
	_botao(conteudo, "Voltar", _pausa if GerenciadorJogo.em_jogo else _titulo)
	_focar()

func _mercado(categoria: String = "inicio") -> void:
	if not GerenciadorRotina.pode_comprar():
		if GerenciadorRotina.perto(GerenciadorRotina.FEIRA) and GerenciadorTempo.minutos < 480:
			_abrir("fechada", "Feira", "Atendimento das 08:00 às 18:00.")
			_botao(conteudo, "Esperar até as 08:00", func(): GerenciadorTempo.avancar_minutos(480 - GerenciadorTempo.minutos); _mercado())
			_botao(conteudo, "Voltar", _fechar)
			_focar()
		return
	_abrir("feira", "Feira", "Saldo: R$ %.2f. Escolha o que sua roça precisa." % aurora.dinheiro)
	if categoria == "sementes":
		for tipo in GerenciadorRotina.CULTURAS:
			var chave: String = tipo
			var cultura: DadosPlantacao = GerenciadorRotina.CULTURAS[tipo]
			_botao(conteudo, "%s · semente R$ %.0f" % [cultura.nome_planta, cultura.custo_semente], func(): GerenciadorJogo.comprar(chave); _mercado("sementes"))
			_rotulo(conteudo, "%d dias irrigados · %d L por rega · venda R$ %.0f" % [cultura.dias_crescimento, cultura.necessidade_agua, cultura.preco_venda], 13)
	elif categoria == "insumos":
		_rotulo(conteudo, "A água comprada vai para a cisterna. Vá até ela para encher o regador.", 13)
		_botao(conteudo, "Água: +40 L na cisterna · R$ 5", func(): GerenciadorJogo.comprar("agua"); _mercado("insumos"))
		_botao(conteudo, "Rapadura: +30 de energia · R$ 8", func(): GerenciadorJogo.comprar("rapadura"); _mercado("insumos"))
		var ampliar := _botao(conteudo, "Ampliar cisterna para 240 L · R$ 40", func(): GerenciadorJogo.comprar("cisterna"); _mercado("insumos"))
		ampliar.disabled = GerenciadorJogo.cisterna_melhorada
	elif categoria == "adubos":
		for tipo in GerenciadorRotina.ADUBOS:
			var chave: String = tipo
			var adubo: DadosFertilizante = GerenciadorRotina.ADUBOS[tipo]
			_botao(conteudo, "%s · R$ %.0f" % [adubo.nome, adubo.preco], func(): GerenciadorJogo.comprar(chave); _mercado("adubos"))
			_rotulo(conteudo, adubo.descricao, 13)
		_rotulo(conteudo, "Uma aplicação por canteiro e ciclo. Selecione com 4; repita 4 para trocar o tipo. Adubo não substitui água.", 13)
		_botao(conteudo, "Entender natural e químico", _fertilizantes)
	else:
		_botao(conteudo, "Sementes", func(): _mercado("sementes"))
		_botao(conteudo, "Água, comida e cisterna", func(): _mercado("insumos"))
		_botao(conteudo, "Fertilizantes: orgânico e mineral", func(): _mercado("adubos"))
		_botao(conteudo, "Aprender sobre adubação", _fertilizantes)
	if categoria != "inicio": _botao(conteudo, "Outros produtos da Feira", _mercado)
	_rotulo(conteudo, mensagem, 13)
	_botao(conteudo, "Voltar à fazenda", _fechar)
	_focar()

func _descansar() -> void:
	if not GerenciadorRotina.perto(GerenciadorRotina.CASA):
		GerenciadorJogo.avisar("Volte à porta da casa, à esquerda da roça, para dormir.")
		return
	_abrir("dormir", "Encerrar o dia?", "A expedição será paga, as culturas crescerão e sua energia será recuperada.")
	_botao(conteudo, "Dormir e salvar", func(): GerenciadorRotina.dormir())
	_botao(conteudo, "Ainda tenho trabalho", _fechar)
	_focar()

func _vitoria() -> void:
	_abrir("vitoria", "A terra floresceu!", "Aurora fortaleceu sua roça e garantiu uma reserva de água para o futuro.")
	_rotulo(conteudo, "%d colheitas • R$ %.2f de resultado • cisterna de %d L

Obrigada por cultivar o Vale da Aurora.
Você pode continuar cuidando da fazenda, sem limite de dias." % [GerenciadorJogo.colheitas, GerenciadorJogo.receita - GerenciadorJogo.custos, GerenciadorJogo.capacidade], 14)
	_botao(conteudo, "Continuar cultivando", func(): _fechar(); GerenciadorJogo.salvar())
	_focar()

func _atualizar() -> void:
	if not status or not aurora:
		return
	var clima: String = "Chuva" if GerenciadorClima.clima_atual == GerenciadorClima.TipoClima.CHUVOSO else ("Seca" if GerenciadorClima.clima_atual == GerenciadorClima.TipoClima.ESTIAGEM_SECA else "Sol")
	status.text = "%s %s | %s | R$ %.0f | Cisterna %d L | Regador %d/12 L" % [GerenciadorTempo.calendario(), GerenciadorTempo.horario(), clima, aurora.dinheiro, GerenciadorJogo.agua, GerenciadorRotina.agua_regador]
	objetivo.text = "Energia %d/100 | Cultivo %d | Colheitas %d/12 | R$ %.0f/100 | Cisterna %s" % [GerenciadorRotina.energia, GerenciadorRotina.nivel(), GerenciadorJogo.colheitas, GerenciadorJogo.receita - GerenciadorJogo.custos, "ampliada" if GerenciadorJogo.cisterna_melhorada else "a ampliar"]
	var item: String = "%s x%d" % [aurora.obter_dados_semente_atual().nome_planta, aurora.inventario_sementes[aurora.semente_atual]]
	if aurora.ferramenta_atual == Aurora.Ferramenta.ADUBO:
		item = "%s x%d" % [GerenciadorRotina.ADUBOS[GerenciadorRotina.adubo_selecionado].nome, GerenciadorRotina.estoque_adubos[GerenciadorRotina.adubo_selecionado]]
	sementes.text = "%s | Q Caderno | %s" % [item, _dica_contexto()]

	aviso.text = mensagem
	aviso.visible = tempo_aviso > 0 and not camada_modal.visible
	for i in range(ferramentas.size()):
		ferramentas[i].add_theme_stylebox_override("normal", estilo_ativo if aurora.ferramenta_atual == i else estilo_normal)

func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_echo():
		return
	if evento.is_action_pressed("abrir_menu"):
		if camada_modal.visible:
			if tela_atual == "titulo": return
			if not GerenciadorJogo.em_jogo: _titulo()
			else: _fechar()
		else: _pausa()
		get_viewport().set_input_as_handled()
	elif not camada_modal.visible:
		if evento.is_action_pressed("abrir_caderno"):
			_caderno()
			get_viewport().set_input_as_handled()
		elif evento.is_action_pressed("abrir_inventario"):
			_inventario()
			get_viewport().set_input_as_handled()
		elif evento.is_action_pressed("passar_dia"):
			_descansar()
			get_viewport().set_input_as_handled()
		elif evento.is_action_pressed("interagir"):
			aurora.modo_mira_mouse = evento is InputEventMouseButton
			_interagir()
			get_viewport().set_input_as_handled()

var intervalo_interface: float = 0
func _process(delta: float) -> void:
	if not get_tree().paused: tempo_aviso = maxf(0, tempo_aviso - delta)
	intervalo_interface += delta
	if intervalo_interface > 0.15:
		intervalo_interface = 0
		_atualizar()

func _contexto() -> String:
	var contexto: String = ""
	var distancia: float = 46
	for par in [["casa", GerenciadorRotina.CASA], ["caixa", GerenciadorRotina.CAIXA], ["feira", GerenciadorRotina.FEIRA], ["lucia", GerenciadorRotina.LUCIA], ["cisterna", GerenciadorRotina.CISTERNA]]:
		var proxima: float = aurora.position.distance_to(par[1])
		if proxima < distancia:
			distancia = proxima
			contexto = par[0]
	return contexto

func _dica_contexto() -> String:
	match _contexto():
		"casa": return "[X/T] dormir em casa"
		"caixa": return "[X] caixa de expedição"
		"feira": return "[X] feira · 08h–18h"
		"lucia": return "X Conversar com Lúcia"
		"cisterna": return "X Encher regador"
	return "X/C Colher"

func _interagir() -> void:
	match _contexto():
		"casa": _descansar()
		"caixa": _expedicao()
		"feira": _mercado()
		"lucia": _lucia()
		"cisterna": _cisterna()
		_:
			var alvo := aurora.get_global_mouse_position() if aurora.modo_mira_mouse else aurora._obter_posicao_alvo_frontal()
			aurora._executar_interacao_canteiro(alvo)

func _inventario() -> void:
	_abrir("bolsa", "Sua bolsa e diário", "Colha, guarde, leve à caixa. Coma para continuar o trabalho.")
	_rotulo(conteudo, "Energia %d/100 • Cultivo nível %d • %d colheitas até o próximo nível" % [GerenciadorRotina.energia, GerenciadorRotina.nivel(), 10 - GerenciadorRotina.experiencia % 10], 13)
	for tipo in GerenciadorRotina.CULTURAS:
		var cultura: DadosPlantacao = GerenciadorRotina.CULTURAS[tipo]
		_rotulo(conteudo, "%s: %d sementes | %d colhidos | %d na expedição" % [cultura.nome_planta, aurora.inventario_sementes[tipo], GerenciadorRotina.producao[tipo], GerenciadorRotina.expedicao[tipo]], 12)
	_rotulo(conteudo, "Regador: %d/12 L. Aprendizados: %d/4." % [GerenciadorRotina.agua_regador, GerenciadorRotina.progresso_educativo()], 14)
	for tipo in GerenciadorRotina.ADUBOS:
		var chave: String = tipo
		_botao(conteudo, "Equipar %s (%d)" % [GerenciadorRotina.ADUBOS[tipo].nome, GerenciadorRotina.estoque_adubos[tipo]], func(): GerenciadorRotina.adubo_selecionado = chave; aurora.selecionar_ferramenta(Aurora.Ferramenta.ADUBO); _fechar())
	_botao(conteudo, "Abrir caderno educativo", _caderno)
	_botao(conteudo, "Comer rapadura (%d) · +30 energia" % GerenciadorRotina.alimentos, func(): GerenciadorRotina.comer(); _inventario())
	var textos := ["Dona Lúcia tem uma encomenda. Converse com ela ao lado da feira.", "Encomenda: leve 3 feijões da bolsa a Dona Lúcia. Recompensa R$35.", "Encomenda concluída! A cozinha comunitária agradece."]
	_rotulo(conteudo, textos[GerenciadorRotina.missao], 12)
	_rotulo(conteudo, "Plano: cuidar das culturas → visitar a feira → enviar produção → dormir.\nMeta da fazenda: 12 colheitas, R$100 de resultado e cisterna ampliada.", 11)
	_botao(conteudo, "Voltar à fazenda", _fechar)
	_focar()

func _expedicao() -> void:
	if not GerenciadorRotina.perto(GerenciadorRotina.CAIXA): return
	_abrir("expedicao", "Caixa de expedição", "Envie agora; o pagamento chega ao dormir. Itens podem ser retirados hoje.")
	_rotulo(conteudo, "Entrega prevista: R$ %.2f" % GerenciadorRotina.valor_expedicao(), 14)
	for tipo in GerenciadorRotina.CULTURAS:
		var chave: String = tipo
		var cultura: DadosPlantacao = GerenciadorRotina.CULTURAS[tipo]
		var linha := HBoxContainer.new()
		conteudo.add_child(linha)
		var enviar := _botao(linha, "Enviar %s (%d) · R$%.0f" % [cultura.nome_planta, GerenciadorRotina.producao[tipo], cultura.preco_venda], func(): GerenciadorRotina.enviar(chave); _expedicao())
		enviar.disabled = GerenciadorRotina.producao[tipo] <= 0
		var retirar := _botao(linha, "Retirar %d" % GerenciadorRotina.expedicao[tipo], func(): GerenciadorRotina.retirar(chave); _expedicao())
		retirar.disabled = GerenciadorRotina.expedicao[tipo] <= 0
	_botao(conteudo, "Enviar toda a produção", func():
		for tipo in GerenciadorRotina.CULTURAS:
			GerenciadorRotina.enviar(tipo, GerenciadorRotina.producao[tipo])
		_expedicao())
	_rotulo(conteudo, "Quer guardar feijão para a encomenda? Deixe 3 unidades na bolsa.", 11)
	_botao(conteudo, "Voltar", _fechar)
	_focar()

func _lucia() -> void:
	var fala := GerenciadorRotina.conversar()
	_abrir("lucia", "Dona Lúcia", "Amizade: %d/250 • Uma boa conversa a cada dia." % GerenciadorRotina.amizade)
	_rotulo(conteudo, fala, 13)
	if GerenciadorRotina.missao == 0:
		_botao(conteudo, "Aceitar encomenda: 3 feijões · R$35", func(): GerenciadorRotina.aceitar_missao(); _lucia())
	elif GerenciadorRotina.missao == 1:
		_botao(conteudo, "Entregar 3 feijões da bolsa", func(): GerenciadorRotina.entregar_missao(); _lucia())
	else:
		_rotulo(conteudo, "A cozinha comunitária recebeu sua entrega. Muito obrigada!", 12)
	_botao(conteudo, "Aprender sobre adubação", _fertilizantes)
	_botao(conteudo, "Até amanhã, Dona Lúcia", _fechar)
	_focar()

func _resumo(dados: Dictionary) -> void:
	_abrir("resumo", "Noite na fazenda · Dia %d" % dados.dia, "Entrega concluída. Progresso salvo. Amanhã tem mais vida na roça.")
	for tipo in dados.itens:
		if dados.itens[tipo] > 0:
			var cultura: DadosPlantacao = GerenciadorRotina.CULTURAS[tipo]
			_rotulo(conteudo, "%d × %s = R$ %.2f" % [dados.itens[tipo], cultura.nome_planta, dados.itens[tipo] * cultura.preco_venda], 13)
	_rotulo(conteudo, "Vendas: R$ %.2f | Resgate: R$ %.2f\nSaldo: R$ %.2f | Energia ao acordar: %d/100" % [dados.vendas, dados.multa, aurora.dinheiro, GerenciadorRotina.energia], 14)
	if dados.forcado:
		_rotulo(conteudo, "Aurora desmaiou às 02:00 e foi levada para casa. Amanhã, tente dormir antes da meia-noite.", 12)
	_botao(conteudo, "Ver conquista" if GerenciadorJogo.concluido else "Começar o próximo dia · 06:00", _vitoria if GerenciadorJogo.concluido else _fechar)
	_focar()

func _audio_menu() -> void:
	_abrir("audio", "Sons do Vale", "Música original, natureza e sons de trabalho. Ajuste como preferir.")
	var nomes := {"Musica": "Trilha instrumental", "Efeitos": "Ferramentas, passos e menus", "Ambiente": "Natureza e chuva"}
	for canal in ["Musica", "Efeitos", "Ambiente"]:
		var chave: String = canal
		var rotulo := _rotulo(conteudo, "%s: %d%%" % [nomes[canal], roundi(GerenciadorAudio.volumes[canal] * 100)], 13)
		var controle := HSlider.new()
		controle.min_value = 0
		controle.max_value = 100
		controle.step = 1
		controle.value = GerenciadorAudio.volumes[canal] * 100
		controle.custom_minimum_size.y = 22
		conteudo.add_child(controle)
		controle.value_changed.connect(func(valor: float):
			GerenciadorAudio.definir_volume(chave, valor / 100.0)
			rotulo.text = "%s: %d%%" % [nomes[chave], roundi(valor)])
		controle.drag_ended.connect(func(_alterado: bool): GerenciadorAudio.salvar_preferencias())
		controle.focus_exited.connect(GerenciadorAudio.salvar_preferencias)
	var silencio := CheckButton.new()
	silencio.text = "Silenciar todos os sons"
	silencio.button_pressed = GerenciadorAudio.silenciado
	silencio.toggled.connect(func(valor: bool): GerenciadorAudio.definir_silencio(valor); GerenciadorAudio.salvar_preferencias())
	conteudo.add_child(silencio)
	_botao(conteudo, "Voltar e guardar ajustes", func():
		GerenciadorAudio.salvar_preferencias()
		if GerenciadorJogo.em_jogo: _pausa()
		else: _titulo())
	_focar()

func _cisterna() -> void:
	_abrir("cisterna", "Cisterna", "A chuva fica guardada aqui para irrigar nos dias secos.")
	_rotulo(conteudo, "Reserva: %d/%d L\nSeu regador: %d/12 L" % [GerenciadorJogo.agua, GerenciadorJogo.capacidade, GerenciadorRotina.agua_regador], 16)
	_botao(conteudo, "Encher o regador", func(): GerenciadorRotina.encher_regador(); _cisterna())
	_rotulo(conteudo, mensagem, 13)
	_rotulo(conteudo, "Abastecer transfere água; não cria uma reserva nova. A chuva e as compras enchem a cisterna. A água é consumida ao regar.", 14)
	_botao(conteudo, "Aprender a economizar água", func(): _licao("agua"))
	_botao(conteudo, "Voltar à fazenda", _fechar)
	_focar()

func _caderno() -> void:
	_abrir("caderno", "Caderno da roça", "Aprenda fazendo: %d de 4 experiências concluídas." % GerenciadorRotina.progresso_educativo())
	var passos := {"agua": "Buscar água na cisterna", "solo": "Aplicar uma dose de adubo", "fisica": "Empurrar uma caixa", "quiz": "Responder ao desafio do solo"}
	for chave in passos:
		_rotulo(conteudo, ("Feito: " if GerenciadorRotina.aprendizados[chave] else "Experimente: ") + passos[chave], 13)
	_botao(conteudo, "Água, chuva e cisternas", func(): _licao("agua"))
	_botao(conteudo, "Natural e químico: diferenças", _fertilizantes)
	_botao(conteudo, "Massa, movimento e atrito", func(): _licao("fisica"))
	_botao(conteudo, "Desafio: escolher com cuidado", _quiz_solo)
	_botao(conteudo, "Fontes e leitura complementar", _fontes)
	_botao(conteudo, "Voltar", _fechar if GerenciadorJogo.em_jogo else _titulo)
	_focar()

func _fertilizantes() -> void:
	_abrir("fertilizantes", "Conheça os fertilizantes", "Adubos fornecem nutrientes. A escolha depende do solo, da cultura e do manejo.")
	_botao(conteudo, "Orgânico: composto natural", func(): _licao("organico"))
	_botao(conteudo, "Mineral: o chamado químico", func(): _licao("mineral"))
	_botao(conteudo, "Dose certa e cuidado com a água", func(): _licao("responsavel"))
	_botao(conteudo, "Desafio do solo", _quiz_solo)
	_botao(conteudo, "Voltar ao caderno", _caderno)
	_focar()

func _licao(tipo: String) -> void:
	var titulos := {"agua": "Cada litro importa", "organico": "Composto orgânico", "mineral": "Fertilizante mineral", "responsavel": "Planejar antes de adubar", "fisica": "Objetos têm massa"}
	var textos := {
		"agua": "Cisternas armazenam a água captada da chuva. No semiárido, isso ajuda a atravessar períodos secos. A reserva é limitada: irrigar com planejamento é tão importante quanto captar.\n\nNo jogo, leve o regador à cisterna com X. Ele carrega até 12 L. Regar retira água do regador, e abastecer retira da cisterna. Chuva molha os canteiros preparados sem gastar sua reserva. Observe a necessidade de cada cultura.",
		"organico": "Composto orgânico vem da transformação de resíduos vegetais e outros materiais orgânicos. Ele acrescenta matéria orgânica, favorece a estrutura e a vida do solo e pode ajudar a reter umidade.\n\nMuitos nutrientes precisam da decomposição para ficar disponíveis; isso depende do material e das condições do solo. Use composto bem maturado. Materiais frescos ou mal tratados podem causar problemas.\n\nNeste jogo: mantém uma noite extra de umidade e dá um dia de crescimento após duas noites irrigadas. Estes números são uma simplificação, não doses ou prazos reais.",
		"mineral": "Fertilizantes minerais apresentam nutrientes com composição conhecida e geralmente concentrada. Podem vir do processamento de minerais ou de fabricação industrial. Produtos solúveis disponibilizam nutrientes rapidamente; também existem formulações de liberação lenta.\n\nEles não acrescentam a mesma matéria orgânica que um composto. O uso deve considerar a análise do solo e a necessidade da cultura. Fertilizante e agrotóxico têm funções diferentes.\n\nNeste jogo, o produto mineral solúvel dá um dia de crescimento na primeira noite irrigada; não conserva umidade. O efeito é simplificado e não substitui água.",
		"responsavel": "Todo adubo contém substâncias químicas, inclusive o orgânico. Natural não significa isento de risco, e mineral não significa automaticamente inadequado.\n\nOrgânicos e minerais podem causar perdas de nutrientes e poluir a água quando usados de modo incorreto. A matéria orgânica tem funções que apenas fornecer nutrientes não resolve. Os dois tipos podem se complementar em um manejo planejado.\n\nNa prática, análise do solo, composição do produto, necessidade da cultura e orientação técnica ajudam a definir a dose. Não copie as quantidades do jogo para uma plantação real. Aqui, limitamos a uma aplicação por canteiro e ciclo para incentivar o planejamento.",
		"fisica": "As caixas pequenas podem ser empurradas. Elas têm massa: precisam de uma força para ganhar movimento. A inércia faz o movimento continuar por um instante.\n\nRepresentamos a resistência do chão com amortecimento, que faz a caixa perder velocidade. Colisões impedem que atravesse casas, cercas e outras caixas. Essa é uma simulação simplificada vista de cima.\n\nExperimente empurrar e soltar. Deixe livre a passagem para a casa e a cisterna. Se quiser recomeçar, use Esc → Organizar caixas móveis."
	}
	_abrir("licao", titulos[tipo], "Cuidar da roça também é entender o que acontece nela.")
	_rotulo(conteudo, textos[tipo], 14)
	_botao(conteudo, "Voltar ao caderno", _caderno)
	_focar()

func _quiz_solo() -> void:
	_abrir("quiz", "Desafio do solo", "Qual escolha ajuda a cuidar da terra e da água?")
	_botao(conteudo, "Usar bastante composto: natural nunca polui", func(): _resposta_quiz(false))
	_botao(conteudo, "Planejar tipo e dose conforme solo e cultura", func(): _resposta_quiz(true))
	_botao(conteudo, "Trocar toda a rega por fertilizante mineral", func(): _resposta_quiz(false))
	_botao(conteudo, "Estudar antes de responder", _fertilizantes)
	_focar()

func _resposta_quiz(correta: bool) -> void:
	if correta: GerenciadorRotina.aprender("quiz", "Boa escolha! Solo, cultura e dose precisam ser considerados juntos.")
	_abrir("resposta", "Muito bem!" if correta else "Vamos pensar juntos", "Não há perda de dinheiro ou energia neste desafio.")
	_rotulo(conteudo, "Planejar o tipo, a dose e o momento de aplicação ajuda a nutrir as plantas e reduzir perdas. Orgânicos também podem causar poluição em excesso. Fertilizante fornece nutrientes; água continua necessária.", 14)
	_botao(conteudo, "Voltar ao caderno" if correta else "Tentar de novo", _caderno if correta else _quiz_solo)
	_focar()

func _fontes() -> void:
	_abrir("fontes", "Para aprender mais", "Solo e adubação: materiais públicos da Embrapa. Os efeitos numéricos são simplificações didáticas.")
	for fonte in [
		["Matéria orgânica e solo", "https://www.embrapa.br/web/agencia-de-informacao-tecnologica/cultivos/pimenta/producao/manejo-do-solo/adubacao-organica"],
		["Perdas de nutrientes e ambiente", "https://www.embrapa.br/en/web/agencia-de-informacao-tecnologica/tematicas/agricultura-e-meio-ambiente/qualidade/residuos/perdas-de-nutrientes"],
		["Compostagem na agricultura", "https://www.embrapa.br/busca-de-solucoes-tecnologicas/-/produto-servico/129/reciclagem-de-residuos-organicos-para-uso-na-agricultura"],
		["Nutrição e análise do solo", "https://www.embrapa.br/web/agencia-de-informacao-tecnologica/cultivos/tomate/producao/manejo-do-solo/adubacao-e-nutricao"]
	]:
		var endereco: String = fonte[1]
		_botao(conteudo, "Abrir Embrapa: " + fonte[0], func(): OS.shell_open(endereco))
	_rotulo(conteudo, "As leituras externas precisam de internet; as lições do caderno funcionam offline.", 13)
	_botao(conteudo, "Voltar ao caderno", _caderno)
	_focar()
