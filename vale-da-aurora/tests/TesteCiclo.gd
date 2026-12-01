extends Node
var verificacoes: int = 0
var falhas: int = 0
var aurora: Aurora
var canteiro: Canteiro
var hud: HUD
const COORD := Vector2i(18, 12)

func conferir(condicao: bool, descricao: String) -> void:
	verificacoes += 1
	if not condicao:
		falhas += 1
		push_error(descricao)
	else:
		print("OK: ", descricao)

func acao(coord: Vector2i, ferramenta: int) -> void:
	await get_tree().create_timer(0.25, true).timeout
	if ferramenta == 1 and GerenciadorRotina.agua_regador < 4 and GerenciadorJogo.agua > 0:
		aurora.position = GerenciadorRotina.CISTERNA + Vector2(0, 12)
		GerenciadorRotina.encher_regador()
	var alvo := canteiro.to_global(canteiro.map_to_local(coord))
	aurora.position = alvo + Vector2(0, 20)
	canteiro.interagir_com_celula(alvo, ferramenta, aurora.obter_dados_semente_atual())

func dormir() -> void:
	aurora.position = GerenciadorRotina.CASA + Vector2(0, 10)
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
	conferir(GerenciadorTempo.minutos == 360 and GerenciadorRotina.energia == 100, "Jornada começa às 06h com energia cheia")
	conferir(not GerenciadorJogo.comprar("feijao"), "Não permite comprar longe da barraca")
	aurora.position = GerenciadorRotina.FEIRA
	conferir(not GerenciadorJogo.comprar("feijao"), "Feira fechada antes das 08h")
	GerenciadorTempo.avancar_minutos(120)
	conferir(GerenciadorJogo.comprar("feijao") and aurora.dinheiro == 20, "Feira abre às 08h e debita compra")
	GerenciadorTempo.minutos = 1080
	conferir(not GerenciadorJogo.comprar("feijao"), "Feira fecha às 18h")
	GerenciadorTempo.minutos = 480
	var minutos := GerenciadorTempo.minutos
	hud._inventario()
	await get_tree().create_timer(8, true).timeout
	conferir(GerenciadorTempo.minutos == minutos, "Bolsa e menus pausam o relógio")
	hud._fechar()
	GerenciadorTempo.avancar_minutos(10)
	conferir(GerenciadorTempo.horario() == "08:10", "Relógio avança em blocos de dez minutos")
	GerenciadorRotina.energia = 0
	await acao(COORD, 0)
	conferir(canteiro.estados_celulas[COORD] == 0, "Sem energia não ara o solo")
	conferir(GerenciadorRotina.comer() and GerenciadorRotina.energia == 30 and GerenciadorRotina.alimentos == 1, "Comida recupera energia e consome estoque")
	await acao(COORD, 0)
	conferir(GerenciadorRotina.energia == 26 and canteiro.estados_celulas[COORD] == 1, "Enxada prepara solo e gasta energia")
	var energia := GerenciadorRotina.energia
	await acao(COORD, 0)
	conferir(GerenciadorRotina.energia == energia, "Ação inválida não gasta energia")
	await acao(COORD, 2)
	conferir(aurora.inventario_sementes.feijao == 5 and GerenciadorRotina.energia == 25, "Plantar consome uma semente e energia")
	await acao(COORD, 1)
	conferir(GerenciadorJogo.agua + GerenciadorRotina.agua_regador == 78 and GerenciadorRotina.energia == 22, "Regar consome água e energia")
	await acao(COORD, 1)
	conferir(GerenciadorJogo.agua + GerenciadorRotina.agua_regador == 78 and GerenciadorRotina.energia == 22, "Rega repetida não gasta recursos")
	var dia := GerenciadorTempo.dia_atual
	conferir(not GerenciadorRotina.dormir() and GerenciadorTempo.dia_atual == dia, "Dormir exige voltar à casa")
	await dormir()
	conferir(GerenciadorRotina.energia == 100 and GerenciadorTempo.minutos == 360, "Dormir recupera energia e volta às 06h")
	conferir(canteiro.plantas_no_canteiro[COORD].dias_crescidos == 1, "Culturas crescem durante a noite se irrigadas")
	await dormir()
	conferir(canteiro.plantas_no_canteiro[COORD].dias_crescidos == 1, "Dia seco não conta para crescimento")
	for i in range(3):
		await acao(COORD, 1)
		await dormir()
	conferir(canteiro.plantas_no_canteiro[COORD].esta_pronta_para_colheita(), "Feijão amadurece após quatro dias irrigados")
	var saldo := aurora.dinheiro
	await acao(COORD, 0)
	conferir(GerenciadorRotina.producao.feijao == 1 and aurora.dinheiro == saldo, "Colher vai para a bolsa, sem venda instantânea")
	conferir(canteiro.plantas_no_canteiro[COORD].em_rebrota and not canteiro.plantas_no_canteiro[COORD].esta_pronta_para_colheita(), "Feijão permanece no solo e inicia rebrota")
	conferir(not GerenciadorRotina.enviar("feijao"), "Expedição exige proximidade da caixa")
	aurora.position = GerenciadorRotina.CAIXA + Vector2(0, 12)
	conferir(GerenciadorRotina.enviar("feijao") and GerenciadorRotina.producao.feijao == 0 and GerenciadorRotina.valor_expedicao() == 12, "Enviar transfere item para expedição")
	GerenciadorRotina.retirar("feijao")
	conferir(GerenciadorRotina.producao.feijao == 1 and GerenciadorRotina.valor_expedicao() == 0, "É possível retirar antes da entrega")
	GerenciadorRotina.enviar("feijao")
	await dormir()
	conferir(aurora.dinheiro == saldo + 12 and GerenciadorJogo.receita == 12 and GerenciadorRotina.valor_expedicao() == 0, "Noite paga entrega exatamente uma vez")
	await dormir()
	conferir(aurora.dinheiro == saldo + 12, "Noite seguinte não duplica pagamento")
	for i in range(2):
		await acao(COORD, 1)
		await dormir()
	conferir(canteiro.plantas_no_canteiro[COORD].esta_pronta_para_colheita(), "Rebrota madura após dois dias irrigados")
	await acao(COORD, 0)
	aurora.position = GerenciadorRotina.LUCIA
	GerenciadorRotina.conversar()
	GerenciadorRotina.conversar()
	conferir(GerenciadorRotina.amizade == 10, "Conversa aumenta amizade apenas uma vez por dia")
	GerenciadorRotina.aceitar_missao()
	conferir(not GerenciadorRotina.entregar_missao(), "Encomenda exige as três unidades na bolsa")
	GerenciadorRotina.producao.feijao = 3
	saldo = aurora.dinheiro
	conferir(GerenciadorRotina.entregar_missao() and aurora.dinheiro == saldo + 35 and GerenciadorRotina.producao.feijao == 0, "Encomenda consome produção e recompensa uma vez")
	conferir(not GerenciadorRotina.entregar_missao() and aurora.dinheiro == saldo + 35, "Encomenda não repete recompensa")
	GerenciadorRotina.producao.milho = 2
	GerenciadorRotina.expedicao.mandioca = 1
	GerenciadorRotina.energia = 47
	GerenciadorRotina.alimentos = 4
	GerenciadorTempo.minutos = 910
	GerenciadorJogo.salvar()
	GerenciadorRotina.reiniciar()
	conferir(GerenciadorJogo.carregar() and GerenciadorRotina.energia == 47 and GerenciadorRotina.alimentos == 4 and GerenciadorTempo.minutos == 910, "Salvamento restaura energia, comida e relógio")
	conferir(GerenciadorRotina.producao.milho == 2 and GerenciadorRotina.expedicao.mandioca == 1, "Restaura produção e expedição pendente sem vender no carregamento")
	conferir(GerenciadorRotina.missao == 2 and GerenciadorRotina.amizade == 60 and canteiro.plantas_no_canteiro[COORD].em_rebrota, "Salvamento restaura missão, amizade e rebrota")
	# Simula o formato da edição anterior removendo apenas os campos novos.
	var legado := GerenciadorJogo.ler_salvo()
	legado.erase("rotina")
	legado.erase("minutos")
	var arquivo := FileAccess.open(GerenciadorJogo.ARQUIVO, FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(legado))
	arquivo.close()
	saldo = aurora.dinheiro
	conferir(GerenciadorJogo.carregar() and aurora.dinheiro == saldo and GerenciadorRotina.energia == 100 and GerenciadorTempo.minutos == 360, "Salvamento antigo migra sem perder saldo ou culturas")
	GerenciadorTempo.minutos = 1440
	await dormir()
	conferir(GerenciadorRotina.energia == 80, "Dormir após meia-noite reduz recuperação")
	saldo = aurora.dinheiro
	GerenciadorTempo.minutos = 1550
	GerenciadorTempo.avancar_minutos(10)
	conferir(GerenciadorTempo.minutos == 360 and GerenciadorRotina.energia == 60 and aurora.position.distance_to(GerenciadorRotina.CASA) < 20, "Às 02h desmaia e acorda em casa")
	conferir(aurora.dinheiro == saldo - minf(20, floorf(saldo * 0.1)), "Resgate cobra 10% limitado a R$20")
	hud._fechar()
	GerenciadorClima.chance_chuva = 1
	GerenciadorJogo.agua = 0
	await dormir()
	conferir(GerenciadorJogo.agua == 40 and canteiro.estados_celulas[COORD] == 2, "Chuva abastece a cisterna e rega os canteiros")
	GerenciadorClima.chance_chuva = 0
	# Campanha completa em economia real, sem dinheiro ou colheitas artificiais.
	GerenciadorJogo.nova_jornada()
	hud._fechar()
	var culturas := ["feijao", "feijao", "feijao", "feijao", "feijao", "mandioca", "mandioca", "mandioca", "milho", "milho", "mandioca", "mandioca"]
	for i in range(culturas.size()):
		var coord := Vector2i(15 + i % 9, 9 + i / 9 as int)
		var tipo: String = culturas[i]
		aurora.semente_atual = tipo
		aurora.semente_selecionada = aurora.obter_dados_semente_atual()
		if aurora.inventario_sementes[tipo] <= 0:
			aurora.position = GerenciadorRotina.FEIRA
			GerenciadorTempo.minutos = 480
			GerenciadorJogo.comprar(tipo)
		await acao(coord, 0)
		await acao(coord, 2)
		while not canteiro.plantas_no_canteiro[coord].esta_pronta_para_colheita():
			if GerenciadorJogo.agua < 4:
				aurora.position = GerenciadorRotina.FEIRA
				GerenciadorTempo.minutos = 480
				GerenciadorJogo.comprar("agua")
			await acao(coord, 1)
			await dormir()
		await acao(coord, 0)
		aurora.position = GerenciadorRotina.CAIXA
		GerenciadorRotina.enviar(tipo)
		await dormir()
	aurora.position = GerenciadorRotina.FEIRA
	GerenciadorTempo.minutos = 480
	GerenciadorJogo.comprar("cisterna")
	conferir(GerenciadorJogo.concluido and GerenciadorJogo.colheitas >= 12, "Campanha completa alcança objetivo com cultivo, expedição, compras e descanso reais")
	conferir(GerenciadorRotina.nivel() >= 2, "Colheitas aumentam nível de cultivo")
	print("RESULTADO: %d verificações, %d falhas" % [verificacoes, falhas])
	GerenciadorAudio.parar()
	await get_tree().create_timer(0.15, true).timeout
	# Aguarda tempo real do mixer mesmo quando a simulação usa --fixed-fps.
	OS.delay_msec(200)
	await get_tree().process_frame
	get_tree().quit(1 if falhas else 0)
