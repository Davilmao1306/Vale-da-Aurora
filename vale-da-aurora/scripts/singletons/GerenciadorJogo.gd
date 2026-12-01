extends Node
## Valores de balanceamento da demonstração; não são recomendações agronômicas reais.
signal estado_alterado
signal aviso_emitido(texto: String)
signal objetivo_concluido
signal evento_sonoro(nome: String)
const ARQUIVO := "user://fazenda_v1.json"
var agua: int = 80
var capacidade: int = 120
var agua_usada: int = 0
var colheitas: int = 0
var receita: float = 0.0
var custos: float = 0.0
var cisterna_melhorada: bool = false
var concluido: bool = false
var em_jogo: bool = false
var dica_inicial: bool = true

func _ready() -> void:
	GerenciadorTempo.dia_passou.connect(_amanhecer)

func avisar(texto: String) -> void:
	aviso_emitido.emit(texto)

func consumir_agua(litros: int) -> bool:
	if GerenciadorRotina.agua_regador < litros:
		avisar("Regador vazio. Busque água na cisterna [X].")
		return false
	GerenciadorRotina.agua_regador -= litros
	agua_usada += litros
	estado_alterado.emit()
	return true

func _amanhecer(_dia: int) -> void:
	if GerenciadorClima.clima_atual == GerenciadorClima.TipoClima.CHUVOSO:
		agua = mini(capacidade, agua + (80 if cisterna_melhorada else 40))
		avisar("Chuva! O solo foi irrigado e a cisterna captou água.")
	else:
		avisar("Novo dia. Regue as culturas e cuide da reserva de água.")
	estado_alterado.emit()

func registrar_colheita(_valor: float) -> void:
	colheitas += 1
	estado_alterado.emit()
	verificar_objetivo()

func verificar_objetivo() -> void:
	if not concluido and colheitas >= 12 and receita - custos >= 100.0 and cisterna_melhorada:
		concluido = true
		objetivo_concluido.emit()

func comprar(tipo: String) -> bool:
	var aurora: Aurora = get_tree().get_first_node_in_group("aurora") as Aurora
	if not aurora:
		return false
	if not GerenciadorRotina.pode_comprar():
		return false
	var preco: float = 0.0
	var quantidade: int = 1
	match tipo:
		"feijao": preco = 4.0
		"mandioca": preco = 6.0
		"milho": preco = 8.0
		"agua": preco = 5.0
		"rapadura": preco = GerenciadorRotina.COMIDA.preco
		"cisterna": preco = 40.0
		"composto", "mineral": preco = GerenciadorRotina.ADUBOS[tipo].preco
		_: return false
	if tipo == "agua" and agua == capacidade:
		avisar("A cisterna já está cheia.")
		return false
	if tipo == "cisterna" and cisterna_melhorada:
		avisar("A cisterna já foi ampliada.")
		return false
	if aurora.dinheiro < preco:
		avisar("Saldo insuficiente. Colha e venda suas culturas.")
		return false
	aurora.adicionar_dinheiro(-preco)
	evento_sonoro.emit("compra")
	custos += preco
	if GerenciadorRotina.ADUBOS.has(tipo):
		GerenciadorRotina.estoque_adubos[tipo] += 1
	elif tipo == "rapadura":
		GerenciadorRotina.alimentos += 1
	elif tipo == "agua":
		agua = mini(capacidade, agua + 40)
	elif tipo == "cisterna":
		capacidade = 240
		cisterna_melhorada = true
	else:
		aurora.inventario_sementes[tipo] += quantidade
		aurora.atualizar_hud_sementes()
	estado_alterado.emit()
	avisar("Compra realizada. Obrigada por apoiar a feira local!")
	verificar_objetivo()
	salvar()
	return true

func salvar() -> bool:
	if not em_jogo:
		return false
	var aurora: Aurora = get_tree().get_first_node_in_group("aurora") as Aurora
	var canteiro: Canteiro = get_tree().get_first_node_in_group("canteiros") as Canteiro
	if not aurora or not canteiro:
		return false
	var dados: Dictionary = {
		"versao": 1, "dia": GerenciadorTempo.dia_atual,
		"objetos": serializar_objetos(),
		"minutos": GerenciadorTempo.minutos, "rotina": GerenciadorRotina.serializar(),
		"clima": GerenciadorClima.clima_atual, "dias_secos": GerenciadorClima.dias_sem_chuva,
		"agua": agua, "capacidade": capacidade, "agua_usada": agua_usada,
		"colheitas": colheitas, "receita": receita, "custos": custos,
		"cisterna": cisterna_melhorada, "concluido": concluido,
		"dinheiro": aurora.dinheiro, "sementes": aurora.inventario_sementes,
		"semente": aurora.semente_atual, "ferramenta": aurora.ferramenta_atual,
		"x": aurora.position.x, "y": aurora.position.y, "canteiro": canteiro.serializar()
	}
	var arquivo := FileAccess.open(ARQUIVO + ".tmp", FileAccess.WRITE)
	if not arquivo:
		avisar("Não foi possível salvar neste dispositivo.")
		return false
	arquivo.store_string(JSON.stringify(dados))
	arquivo.close()
	var erro := DirAccess.rename_absolute(ARQUIVO + ".tmp", ARQUIVO)
	if erro != OK:
		avisar("Não foi possível concluir o salvamento.")
	return erro == OK

func ler_salvo() -> Dictionary:
	if not FileAccess.file_exists(ARQUIVO):
		return {}
	var dados = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if not dados is Dictionary or dados.get("versao", 0) != 1:
		return {}
	for chave in ["dia", "clima", "dias_secos", "agua", "capacidade", "agua_usada", "colheitas", "receita", "custos", "dinheiro", "ferramenta", "x", "y"]:
		if not dados.get(chave) is float and not dados.get(chave) is int:
			return {}
	if not dados.get("sementes") is Dictionary or not dados.get("canteiro") is Array:
		return {}
	if not dados.get("cisterna") is bool or not dados.get("concluido") is bool:
		return {}
	if dados.get("semente", "") not in ["feijao", "mandioca", "milho"]:
		return {}
	for chave in ["feijao", "mandioca", "milho"]:
		if not dados.sementes.get(chave) is float and not dados.sementes.get(chave) is int:
			return {}
	for celula in dados.canteiro:
		if not celula is Dictionary or not celula.has_all(["x", "y", "solo"]):
			return {}
		if celula.has("cultura") and not celula.has_all(["fase", "secos"]):
			return {}
	return dados

func carregar() -> bool:
	var dados := ler_salvo()
	if dados.is_empty():
		avisar("Nenhum progresso válido foi encontrado.")
		return false
	var aurora: Aurora = get_tree().get_first_node_in_group("aurora") as Aurora
	var canteiro: Canteiro = get_tree().get_first_node_in_group("canteiros") as Canteiro
	GerenciadorTempo.dia_atual = int(dados.dia)
	GerenciadorTempo.minutos = clampi(int(dados.get("minutos", 360)), 360, 1550)
	GerenciadorTempo.acumulador = 0
	GerenciadorRotina.restaurar(dados.get("rotina", {}))
	GerenciadorClima.clima_atual = int(dados.clima)
	GerenciadorClima.dias_sem_chuva = int(dados.dias_secos)
	agua = int(dados.agua)
	capacidade = int(dados.capacidade)
	agua_usada = int(dados.agua_usada)
	colheitas = int(dados.colheitas)
	receita = float(dados.receita)
	custos = float(dados.custos)
	cisterna_melhorada = dados.cisterna
	concluido = dados.concluido
	aurora.dinheiro = float(dados.dinheiro)
	for chave in aurora.inventario_sementes:
		aurora.inventario_sementes[chave] = int(dados.sementes.get(chave, 0))
	aurora.semente_atual = dados.semente
	aurora.position = Vector2(float(dados.x), float(dados.y))
	aurora.semente_selecionada = aurora.obter_dados_semente_atual()
	aurora.selecionar_ferramenta(int(dados.ferramenta))
	canteiro.restaurar(dados.canteiro)
	restaurar_objetos(dados.get("objetos", []))
	em_jogo = true
	estado_alterado.emit()
	return true

func nova_jornada() -> void:
	GerenciadorRotina.reiniciar()
	GerenciadorTempo.minutos = 360
	GerenciadorTempo.acumulador = 0
	agua = 80
	capacidade = 120
	agua_usada = 0
	colheitas = 0
	receita = 0.0
	custos = 0.0
	cisterna_melhorada = false
	concluido = false
	GerenciadorTempo.dia_atual = 1
	GerenciadorClima.clima_atual = GerenciadorClima.TipoClima.ENSOLARADO
	GerenciadorClima.dias_sem_chuva = 1
	var aurora: Aurora = get_tree().get_first_node_in_group("aurora") as Aurora
	aurora.dinheiro = 24.0
	aurora.inventario_sementes = {"feijao": 5, "mandioca": 3, "milho": 2}
	aurora.semente_atual = "feijao"
	aurora.semente_selecionada = aurora.obter_dados_semente_atual()
	aurora.position = Vector2(304, 253)
	aurora.selecionar_ferramenta(Aurora.Ferramenta.ENXADA)
	var canteiro: Canteiro = get_tree().get_first_node_in_group("canteiros") as Canteiro
	canteiro.restaurar([])
	for objeto in get_tree().get_nodes_in_group("objetos_moveis"): objeto.reiniciar()
	em_jogo = true
	estado_alterado.emit()
	salvar()

func serializar_objetos() -> Array:
	var dados: Array = []
	for objeto in get_tree().get_nodes_in_group("objetos_moveis"):
		var posicao: Vector2 = objeto.posicao_para_salvar()
		dados.append({"nome": str(objeto.name), "x": posicao.x, "y": posicao.y})
	return dados

func restaurar_objetos(dados: Array) -> void:
	for objeto in get_tree().get_nodes_in_group("objetos_moveis"):
		objeto.reiniciar()
		for dado in dados:
			if dado is Dictionary and dado.get("nome", "") == str(objeto.name):
				objeto.teleportar(Vector2(float(dado.get("x", objeto.position.x)), float(dado.get("y", objeto.position.y))))
