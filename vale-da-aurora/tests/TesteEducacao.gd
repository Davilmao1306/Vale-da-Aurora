extends Node
var verificacoes: int = 0
var falhas: int = 0
var aurora: Aurora
var canteiro: Canteiro
var hud: HUD
const ORGANICO := Vector2i(17, 12)
const MINERAL := Vector2i(18, 12)
func conferir(condicao: bool, descricao: String) -> void:
	verificacoes += 1
	if not condicao:
		falhas += 1
		push_error(descricao)
	else: print("OK: ", descricao)
func acao(coord: Vector2i, ferramenta: int) -> void:
	await get_tree().create_timer(0.25, true).timeout
	var alvo := canteiro.to_global(canteiro.map_to_local(coord))
	aurora.position = alvo + Vector2(0, 20)
	canteiro.interagir_com_celula(alvo, ferramenta, aurora.obter_dados_semente_atual())
func noite() -> void:
	aurora.position = GerenciadorRotina.CASA + Vector2(0, 12)
	GerenciadorRotina.dormir()
	hud._fechar()
	await get_tree().process_frame
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fazenda := preload("res://scenes/main/Fazenda.tscn").instantiate()
	add_child(fazenda)
	await get_tree().process_frame
	aurora = fazenda.get_node("Aurora") as Aurora
	canteiro = fazenda.get_node("Canteiro") as Canteiro
	hud = fazenda.get_node("HUD") as HUD
	GerenciadorJogo.nova_jornada()
	hud._fechar()
	GerenciadorClima.chance_chuva = 0
	var entrada_controle := InputEventJoypadButton.new()
	entrada_controle.button_index = JOY_BUTTON_START
	entrada_controle.pressed = true
	conferir(InputMap.event_is_action(entrada_controle, "abrir_inventario") and not InputMap.event_is_action(entrada_controle, "abrir_caderno"), "Atalho novo não sobrepõe o inventário do controle")
	conferir(hud.raiz.theme.default_font.get_font_name().contains("Atkinson"), "Interface usa a nova fonte legível")
	conferir(hud.raiz.theme.default_font.has_char(227) and hud.raiz.theme.default_font.has_char(231), "Fonte cobre acentos do português")
	conferir(GerenciadorRotina.agua_regador == 0 and GerenciadorJogo.agua == 80, "Regador inicia vazio, reserva permanece na cisterna")
	conferir(GerenciadorRotina.encher_regador() == 0 and GerenciadorJogo.agua == 80, "Buscar água exige proximidade da cisterna")
	aurora.position = GerenciadorRotina.CISTERNA + Vector2(0, 12)
	conferir(GerenciadorRotina.encher_regador() == 12 and GerenciadorJogo.agua == 68, "Abastecimento transfere exatamente a capacidade do regador")
	conferir(GerenciadorJogo.agua_usada == 0, "Transferência não conta como água usada")
	conferir(GerenciadorRotina.encher_regador() == 0 and GerenciadorJogo.agua == 68, "Regador cheio não retira água extra")
	conferir(GerenciadorJogo.consumir_agua(2) and GerenciadorRotina.agua_regador == 10 and GerenciadorJogo.agua == 68, "Rega consome água carregada, não acesso remoto à reserva")
	conferir(not GerenciadorJogo.consumir_agua(11) and GerenciadorRotina.agua_regador == 10, "Regador sem quantidade suficiente não fica negativo")
	GerenciadorJogo.agua = 1
	conferir(GerenciadorRotina.encher_regador() == 1 and GerenciadorRotina.agua_regador == 11 and GerenciadorJogo.agua == 0, "Reserva baixa permite abastecimento parcial sem criar água")
	conferir(GerenciadorRotina.aprendizados.agua, "Uso real da cisterna registra aprendizagem")
	GerenciadorJogo.nova_jornada()
	hud._fechar()
	aurora.position = GerenciadorRotina.FEIRA
	GerenciadorTempo.minutos = 480
	hud._mercado("adubos")
	conferir(hud.caixa.get_child(0).text == "Feira", "Nome da loja é somente Feira")
	hud._fechar()
	conferir(GerenciadorJogo.comprar("composto") and GerenciadorJogo.comprar("mineral") and aurora.dinheiro == 12, "Feira vende os dois fertilizantes e debita seus preços")
	conferir(GerenciadorRotina.estoque_adubos.composto == 1 and GerenciadorRotina.estoque_adubos.mineral == 1, "Compras entram no inventário de adubos")
	await acao(ORGANICO, 3)
	conferir(GerenciadorRotina.estoque_adubos.composto == 1 and not canteiro.adubos_celulas.has(ORGANICO), "Aplicação em solo cru não gasta produto")
	for coord in [ORGANICO, MINERAL]:
		await acao(coord, 0)
		await acao(coord, 2)
		GerenciadorRotina.adubo_selecionado = "composto" if coord == ORGANICO else "mineral"
		await acao(coord, 3)
	conferir(GerenciadorRotina.estoque_adubos.composto == 0 and GerenciadorRotina.estoque_adubos.mineral == 0, "Cada aplicação usa uma unidade por canteiro")
	GerenciadorRotina.estoque_adubos.mineral = 1
	var energia := GerenciadorRotina.energia
	await acao(ORGANICO, 3)
	conferir(GerenciadorRotina.estoque_adubos.mineral == 1 and GerenciadorRotina.energia == energia, "Dose repetida é bloqueada sem gastar recursos")
	await noite()
	conferir(canteiro.plantas_no_canteiro[ORGANICO].dias_crescidos == 0 and canteiro.plantas_no_canteiro[MINERAL].dias_crescidos == 0, "Adubo não substitui água nem cresce planta seca")
	aurora.position = GerenciadorRotina.CISTERNA + Vector2(0, 12)
	GerenciadorRotina.encher_regador()
	await acao(ORGANICO, 1)
	await acao(MINERAL, 1)
	await noite()
	conferir(canteiro.plantas_no_canteiro[ORGANICO].dias_crescidos == 1 and canteiro.plantas_no_canteiro[MINERAL].dias_crescidos == 2, "Mineral disponibiliza bônus antes do composto")
	conferir(canteiro.estados_celulas[ORGANICO] == 2 and canteiro.estados_celulas[MINERAL] == 1, "Composto conserva uma noite extra de umidade; mineral não")
	var dia := GerenciadorTempo.dia_atual
	GerenciadorJogo.salvar()
	canteiro.restaurar([])
	GerenciadorRotina.reiniciar()
	conferir(GerenciadorJogo.carregar() and GerenciadorTempo.dia_atual == dia, "Carregar não simula passagem de dia")
	conferir(GerenciadorRotina.agua_regador == 8 and canteiro.adubos_celulas[ORGANICO].retencao and canteiro.adubos_celulas[MINERAL].bonus, "Água carregada, fertilidade e efeitos já usados persistem")
	await noite()
	conferir(canteiro.plantas_no_canteiro[ORGANICO].dias_crescidos == 3 and canteiro.plantas_no_canteiro[MINERAL].dias_crescidos == 2, "Composto libera bônus após segunda noite irrigada, sem duplicar bônus mineral")
	conferir(canteiro.estados_celulas[ORGANICO] == 1, "Retenção de umidade do composto não é infinita")
	await acao(ORGANICO, 1)
	await noite()
	await acao(ORGANICO, 0)
	conferir(not canteiro.adubos_celulas.has(ORGANICO), "Colheita encerra a aplicação daquele ciclo")
	# Física real com entrada de movimento e contatos, sem alterar posição da caixa por teste.
	GerenciadorJogo.nova_jornada()
	hud._fechar()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var caixa: ObjetoMovel = get_tree().get_nodes_in_group("objetos_moveis")[0] as ObjetoMovel
	var inicio := caixa.position
	aurora.position = inicio + Vector2(-22, 0)
	Input.action_press("mover_direita")
	await get_tree().create_timer(1.0, true).timeout
	Input.action_release("mover_direita")
	conferir(caixa.position.x > inicio.x + 4, "Aurora empurra caixa por força e colisão reais")
	var velocidade := caixa.linear_velocity.length()
	await get_tree().create_timer(0.8, true).timeout
	conferir(caixa.linear_velocity.length() < velocidade and caixa.linear_velocity.length() < 2, "Caixa desacelera quando deixa de ser empurrada")
	conferir(GerenciadorRotina.aprendizados.fisica, "Movimento real da caixa registra aprendizagem")
	var posicao_salva := caixa.position
	GerenciadorJogo.salvar()
	caixa.reiniciar()
	await get_tree().create_timer(0.1, true).timeout
	GerenciadorJogo.carregar()
	await get_tree().create_timer(0.1, true).timeout
	conferir(caixa.position.distance_to(posicao_salva) < 2, "Posição dos objetos móveis persiste")
	aurora.position = Vector2(240, 238)
	Input.action_press("mover_cima")
	await get_tree().create_timer(0.5, true).timeout
	Input.action_release("mover_cima")
	conferir(aurora.position.y > 224, "Cerca bloqueia passagem pelo trecho fechado")
	aurora.position = Vector2(310, 238)
	Input.action_press("mover_cima")
	await get_tree().create_timer(0.5, true).timeout
	Input.action_release("mover_cima")
	conferir(aurora.position.y < 220, "Abertura da cerca permite entrar na roça")
	var saldo := aurora.dinheiro
	hud._resposta_quiz(false)
	conferir(not GerenciadorRotina.aprendizados.quiz and aurora.dinheiro == saldo, "Erro no desafio ensina sem punição monetária")
	hud._resposta_quiz(true)
	conferir(GerenciadorRotina.aprendizados.quiz, "Resposta correta registra conceito de manejo responsável")
	hud._fechar()
	GerenciadorJogo.salvar()
	var legado := GerenciadorJogo.ler_salvo()
	for chave in ["agua_regador", "adubos", "adubo", "aprendizados"]: legado.rotina.erase(chave)
	legado.erase("objetos")
	var arquivo := FileAccess.open(GerenciadorJogo.ARQUIVO, FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(legado))
	arquivo.close()
	conferir(GerenciadorJogo.carregar() and aurora.dinheiro == saldo and GerenciadorRotina.agua_regador == 0, "Edição anterior migra sem perder dinheiro e começa com regador vazio")
	print("EDUCAÇÃO: %d verificações, %d falhas" % [verificacoes, falhas])
	GerenciadorAudio.parar()
	await get_tree().create_timer(0.15, true).timeout
	# Aguarda tempo real do mixer mesmo quando a simulação usa --fixed-fps.
	OS.delay_msec(200)
	await get_tree().process_frame
	get_tree().quit(1 if falhas else 0)
