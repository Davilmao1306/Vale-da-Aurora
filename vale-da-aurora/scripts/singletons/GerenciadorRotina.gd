extends Node
signal resumo_noturno(dados: Dictionary)
signal acao_executada
signal evento_sonoro(nome: String)
const CASA := Vector2(111, 179)
const FEIRA := Vector2(505, 184)
const CAIXA := Vector2(164, 179)
const LUCIA := Vector2(501, 224)
const CISTERNA := Vector2(113, 229)
const CAPACIDADE_REGADOR := 12
const ADUBOS := {"composto": preload("res://data/items/Composto.tres"), "mineral": preload("res://data/items/Mineral.tres")}
const COMIDA := preload("res://data/items/Rapadura.tres")
const CULTURAS := {
	"feijao": preload("res://data/crops/FeijaoCaupi.tres"),
	"mandioca": preload("res://data/crops/Mandioca.tres"),
	"milho": preload("res://data/crops/Milho.tres")
}
var agua_regador: int = 0
var estoque_adubos: Dictionary = {"composto": 0, "mineral": 0}
var adubo_selecionado: String = "composto"
var aprendizados: Dictionary = {"agua": false, "solo": false, "fisica": false, "quiz": false}
var energia: int = 100
var alimentos: int = 2
var producao: Dictionary = {"feijao": 0, "mandioca": 0, "milho": 0}
var expedicao: Dictionary = {"feijao": 0, "mandioca": 0, "milho": 0}
var experiencia: int = 0
var amizade: int = 0
var ultimo_dialogo: int = 0
var missao: int = 0
var encerrando: bool = false
var ultima_entrega: float = 0
var ultimo_resumo: Dictionary = {}
var energia_amanha: int = 100
var tempo_ferramenta: float = 0.0

func _ready() -> void:
	GerenciadorTempo.dia_encerrado.connect(_liquidar_entregas)
	GerenciadorTempo.dia_passou.connect(_amanhecer)

func _process(delta: float) -> void:
	tempo_ferramenta = maxf(0, tempo_ferramenta - delta)

func aurora() -> Aurora:
	return get_tree().get_first_node_in_group("aurora") as Aurora

func perto(ponto: Vector2, alcance: float = 46.0) -> bool:
	return aurora() != null and aurora().global_position.distance_to(ponto) <= alcance

func nivel() -> int:
	return mini(5, 1 + experiencia / 10 as int)

func usar_energia(custo: int) -> bool:
	if tempo_ferramenta > 0:
		return false
	var gasto := maxi(1, custo - (nivel() - 1) / 2 as int)
	if energia < gasto:
		GerenciadorJogo.avisar("Sem energia. Coma na bolsa [E] ou durma em casa [T].")
		return false
	energia -= gasto
	tempo_ferramenta = 0.22
	acao_executada.emit()
	GerenciadorJogo.estado_alterado.emit()
	return true

func comer() -> bool:
	if alimentos <= 0 or energia >= 100:
		GerenciadorJogo.avisar("Sem rapadura ou energia já completa.")
		return false
	alimentos -= 1
	evento_sonoro.emit("comer")
	energia = mini(100, energia + COMIDA.energia)
	GerenciadorJogo.avisar("Rapadura: +%d de energia." % COMIDA.energia)
	GerenciadorJogo.estado_alterado.emit()
	return true

func registrar_colheita(cultura: DadosPlantacao) -> void:
	for tipo in CULTURAS:
		if CULTURAS[tipo] == cultura:
			producao[tipo] += 1
			evento_sonoro.emit("colheita")
			experiencia += 1
			GerenciadorJogo.registrar_colheita(0)
			GerenciadorJogo.avisar("%s na bolsa! Leve à caixa ao lado da casa para vender." % cultura.nome_planta)
			return

func enviar(tipo: String, quantidade: int = 1) -> bool:
	if not perto(CAIXA) or not producao.has(tipo) or quantidade <= 0 or producao[tipo] < quantidade:
		return false
	producao[tipo] -= quantidade
	expedicao[tipo] += quantidade
	evento_sonoro.emit("expedicao")
	GerenciadorJogo.estado_alterado.emit()
	return true

func retirar(tipo: String) -> void:
	if perto(CAIXA) and expedicao.has(tipo) and expedicao[tipo] > 0:
		producao[tipo] += expedicao[tipo]
		expedicao[tipo] = 0
		GerenciadorJogo.estado_alterado.emit()

func valor_expedicao() -> float:
	var valor: float = 0
	for tipo in expedicao:
		valor += expedicao[tipo] * CULTURAS[tipo].preco_venda
	return valor

func pode_comprar() -> bool:
	if not perto(FEIRA):
		GerenciadorJogo.avisar("Visite a barraca da feira e interaja com [X].")
		return false
	if GerenciadorTempo.minutos < 480 or GerenciadorTempo.minutos >= 1080:
		GerenciadorJogo.avisar("A feira abre das 08:00 às 18:00.")
		return false
	return true

func dormir(forcado: bool = false) -> bool:
	if encerrando or not GerenciadorJogo.em_jogo:
		return false
	if not forcado and not perto(CASA):
		GerenciadorJogo.avisar("Volte à porta da casa para dormir. [T] perto da casa.")
		return false
	encerrando = true
	evento_sonoro.emit("dormir")
	var multa: float = 0
	if forcado:
		multa = minf(20, floorf(aurora().dinheiro * 0.1))
		if multa > 0:
			aurora().adicionar_dinheiro(-multa)
			GerenciadorJogo.custos += multa
	energia_amanha = 60 if forcado else (80 if GerenciadorTempo.minutos >= 1440 else 100)
	var itens := expedicao.duplicate()
	GerenciadorTempo.avancar_dia()
	ultimo_resumo = {"vendas": ultima_entrega, "multa": multa, "itens": itens, "forcado": forcado, "dia": GerenciadorTempo.dia_atual - 1}
	encerrando = false
	GerenciadorJogo.salvar()
	resumo_noturno.emit(ultimo_resumo)
	return true

func _liquidar_entregas() -> void:
	ultima_entrega = valor_expedicao()
	if ultima_entrega > 0:
		aurora().adicionar_dinheiro(ultima_entrega)
		GerenciadorJogo.receita += ultima_entrega
	for tipo in expedicao:
		expedicao[tipo] = 0
	GerenciadorJogo.verificar_objetivo()

func _amanhecer(_dia: int) -> void:
	energia = energia_amanha
	energia_amanha = 100
	tempo_ferramenta = 0
	if aurora(): aurora().position = CASA + Vector2(0, 12)
	GerenciadorJogo.estado_alterado.emit()

func conversar() -> String:
	if not perto(LUCIA): return "Chegue mais perto de Dona Lúcia."
	var primeira_vez := ultimo_dialogo != GerenciadorTempo.dia_atual
	if primeira_vez:
		evento_sonoro.emit("dialogo")
		amizade = mini(250, amizade + 10)
		ultimo_dialogo = GerenciadorTempo.dia_atual
		GerenciadorJogo.estado_alterado.emit()
	var falas := [
		"Separe três feijões para nossa cozinha comunitária. O que nasce aqui também alimenta nossos vizinhos!",
		"Na chuva, a terra recebe água sem regador. Depois, busque água na cisterna para os dias secos.",
		"Composto melhora a matéria orgânica; mineral fornece nutrientes concentrados. Os dois pedem planejamento. Veja o caderno da roça!",
		"Colher é só metade do trabalho: leve a produção à caixa ao lado da sua casa. O pagamento chega de manhã."
	]
	return falas[(GerenciadorTempo.dia_atual - 1) % falas.size()] + ("\n\nAmizade +10 hoje." if primeira_vez else "\n\nJá colocamos a conversa em dia hoje.")

func aceitar_missao() -> void:
	if perto(LUCIA) and missao == 0:
		missao = 1
		GerenciadorJogo.estado_alterado.emit()

func entregar_missao() -> bool:
	if not perto(LUCIA) or missao != 1 or producao.feijao < 3:
		GerenciadorJogo.avisar("Traga 3 feijões na bolsa para Dona Lúcia.")
		return false
	producao.feijao -= 3
	missao = 2
	evento_sonoro.emit("conquista")
	amizade = mini(250, amizade + 50)
	aurora().adicionar_dinheiro(35)
	GerenciadorJogo.avisar("Encomenda entregue! R$ 35 e +50 de amizade com Dona Lúcia.")
	GerenciadorJogo.estado_alterado.emit()
	GerenciadorJogo.salvar()
	return true

func reiniciar() -> void:
	agua_regador = 0
	estoque_adubos = {"composto": 0, "mineral": 0}
	adubo_selecionado = "composto"
	aprendizados = {"agua": false, "solo": false, "fisica": false, "quiz": false}
	energia = 100
	alimentos = 2
	producao = {"feijao": 0, "mandioca": 0, "milho": 0}
	expedicao = producao.duplicate()
	experiencia = 0
	amizade = 0
	ultimo_dialogo = 0
	missao = 0
	ultima_entrega = 0
	ultimo_resumo = {}
	energia_amanha = 100
	encerrando = false
	tempo_ferramenta = 0

func serializar() -> Dictionary:
	return {"agua_regador": agua_regador, "adubos": estoque_adubos, "adubo": adubo_selecionado, "aprendizados": aprendizados, "energia": energia, "alimentos": alimentos, "producao": producao, "expedicao": expedicao, "experiencia": experiencia, "amizade": amizade, "ultimo_dialogo": ultimo_dialogo, "missao": missao, "resumo": ultimo_resumo}

func restaurar(dados: Dictionary) -> void:
	reiniciar()
	agua_regador = clampi(int(dados.get("agua_regador", 0)), 0, CAPACIDADE_REGADOR)
	for tipo in ADUBOS: estoque_adubos[tipo] = maxi(0, int(dados.get("adubos", {}).get(tipo, 0)))
	adubo_selecionado = str(dados.get("adubo", "composto"))
	if not ADUBOS.has(adubo_selecionado): adubo_selecionado = "composto"
	for chave in aprendizados: aprendizados[chave] = bool(dados.get("aprendizados", {}).get(chave, false))
	energia = clampi(int(dados.get("energia", 100)), 0, 100)
	alimentos = maxi(0, int(dados.get("alimentos", 2)))
	experiencia = maxi(0, int(dados.get("experiencia", 0)))
	amizade = clampi(int(dados.get("amizade", 0)), 0, 250)
	ultimo_dialogo = maxi(0, int(dados.get("ultimo_dialogo", 0)))
	missao = clampi(int(dados.get("missao", 0)), 0, 2)
	ultimo_resumo = dados.get("resumo", {})
	for tipo in CULTURAS:
		producao[tipo] = maxi(0, int(dados.get("producao", {}).get(tipo, 0)))
		expedicao[tipo] = maxi(0, int(dados.get("expedicao", {}).get(tipo, 0)))

func encher_regador() -> int:
	if not perto(CISTERNA):
		GerenciadorJogo.avisar("Aproxime-se da cisterna, à esquerda, e interaja com X.")
		return 0
	var quantidade := mini(CAPACIDADE_REGADOR - agua_regador, GerenciadorJogo.agua)
	if quantidade <= 0:
		GerenciadorJogo.avisar("Regador cheio." if agua_regador == CAPACIDADE_REGADOR else "Cisterna vazia: aguarde chuva ou compre água na Feira.")
		return 0
	GerenciadorJogo.agua -= quantidade
	agua_regador += quantidade
	evento_sonoro.emit("regador")
	aprender("agua", "Você abasteceu o regador! Captar chuva ajuda a guardar água para a estiagem.")
	GerenciadorJogo.avisar("Regador: %d/%d L. Cisterna: %d L. A água só é gasta ao regar." % [agua_regador, CAPACIDADE_REGADOR, GerenciadorJogo.agua])
	GerenciadorJogo.estado_alterado.emit()
	return quantidade

func alternar_adubo() -> void:
	adubo_selecionado = "mineral" if adubo_selecionado == "composto" else "composto"
	GerenciadorJogo.estado_alterado.emit()

func aprender(chave: String, explicacao: String) -> void:
	if aprendizados.has(chave) and not aprendizados[chave]:
		aprendizados[chave] = true
		GerenciadorJogo.avisar(explicacao)
		GerenciadorJogo.estado_alterado.emit()

func progresso_educativo() -> int:
	var total: int = 0
	for valor in aprendizados.values():
		if valor: total += 1
	return total
