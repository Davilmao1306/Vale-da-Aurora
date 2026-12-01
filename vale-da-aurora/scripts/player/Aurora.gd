class_name Aurora
extends CharacterBody2D

## Script de controle da protagonista Aurora em "Vale da Aurora".
## Gerencia movimentação em 4 direções, animações direcionais,
## mira do raio de interação, inventário de sementes e uso de ferramentas no semiárido baiano.

# Enum para as ferramentas disponíveis
enum Ferramenta {
	ENXADA,
	REGADOR,
	SEMENTES,
	ADUBO
}

## Sinal emitido sempre que Aurora troca a ferramenta ativa ou o estoque de sementes muda
signal ferramenta_alterada(nova_ferramenta: Ferramenta, quantidade_semente: int)
## Sinal emitido quando o saldo financeiro da Aurora é atualizado
signal dinheiro_alterado(novo_saldo: float)

@export_category("Movimentação")
## Velocidade de caminhada da Aurora em pixels por segundo.
@export var velocidade: float = 90.0

@export_category("Equipamento")
## Ferramenta atualmente selecionada pela jogadora.
@export var ferramenta_atual: Ferramenta = Ferramenta.ENXADA
## Semente selecionada para plantio quando a ferramenta SEMENTES estiver equipada.
@export var semente_selecionada: DadosPlantacao = null

@export_category("Economia e Inventário")
## Saldo monetário de Aurora para compra de sementes e manutenção da fazenda.
var dinheiro: float = 24.0
## Inventário com a quantidade disponível de sementes para cultivo familiar.
var inventario_sementes: Dictionary = {
	"feijao": 5,
	"mandioca": 3,
	"milho": 2
}
## Tipo de semente atualmente selecionado para plantio.
var semente_atual: String = "feijao"

# Referências aos nós filhos
@onready var animacao: AnimatedSprite2D = $AnimatedSprite2D
@onready var colisao: CollisionShape2D = $CollisionShape2D
@onready var raio_interacao: RayCast2D = $RaioInteracao

# Vetor para registrar a direção cardeal para a qual a Aurora está olhando
var direcao_olhar: Vector2 = Vector2.DOWN

## Define se o modo de mira atual está focado no mouse (true) ou no alvo frontal (false)
var modo_mira_mouse: bool = false

func _ready() -> void:
	if not is_in_group("aurora"):
		add_to_group("aurora")
	
	_atualizar_direcao_olhar(direcao_olhar)
	_atualizar_animacao(Vector2.ZERO)
	
	# Inicializa a semente selecionada com base na semente atual
	semente_selecionada = obter_dados_semente_atual()
	var qtd_semente: int = inventario_sementes.get(semente_atual, 0)
	ferramenta_alterada.emit(ferramenta_atual, qtd_semente)
	dinheiro_alterado.emit(dinheiro)

func _process(_delta: float) -> void:
	# Atualiza o indicador de grade no canteiro conforme o alvo atual (mouse ou frente da Aurora)
	var alvo_atual: Vector2 = _obter_posicao_alvo_atual()
	var canteiro = get_tree().get_first_node_in_group("canteiros")
	if canteiro and canteiro.has_method("atualizar_indicador"):
		canteiro.atualizar_indicador(alvo_atual)

func _physics_process(_delta: float) -> void:
	queue_redraw()
	if GerenciadorRotina.tempo_ferramenta > 0:
		velocity = Vector2.ZERO
		return
	# Captura o vetor de entrada usando os inputs mapeados no projeto
	var direcao_entrada: Vector2 = Input.get_vector(
		"mover_esquerda",
		"mover_direita",
		"mover_cima",
		"mover_baixo"
	)
	
	if direcao_entrada != Vector2.ZERO:
		# Ao mover com teclado/controle, prioriza a mira frontal
		modo_mira_mouse = false
		
		# Define a direção cardeal predominante (4 direções: cima, baixo, esquerda, direita)
		var direcao_cardeal: Vector2 = _obter_direcao_cardeal(direcao_entrada)
		_atualizar_direcao_olhar(direcao_cardeal)
		
		velocity = direcao_cardeal * velocidade * (0.7 if GerenciadorRotina.energia <= 10 else 1.0)
		_atualizar_animacao(direcao_entrada)
	else:
		velocity = Vector2.ZERO
		_atualizar_animacao(Vector2.ZERO)
	
	var direcao_empurrao := velocity.normalized()
	move_and_slide()
	for i in range(get_slide_collision_count()):
		var objeto := get_slide_collision(i).get_collider()
		if objeto is RigidBody2D and objeto.has_method("receber_empurrao"):
			objeto.receber_empurrao(direcao_empurrao)
	position = position.clamp(Vector2(26, 102), Vector2(614, 278))

func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_echo():
		return
	# Detecta movimento do mouse para alternar o modo de mira
	if evento is InputEventMouseMotion:
		modo_mira_mouse = true
	elif evento is InputEventKey or evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
		modo_mira_mouse = false
	
	# Seleção de ferramentas via ações mapeadas no Input Map
	if evento.is_action_pressed("equipar_enxada"):
		selecionar_ferramenta(Ferramenta.ENXADA)
	elif evento.is_action_pressed("equipar_regador"):
		selecionar_ferramenta(Ferramenta.REGADOR)
	elif evento.is_action_pressed("equipar_sementes"):
		if ferramenta_atual == Ferramenta.SEMENTES:
			alternar_proxima_semente()
		else:
			selecionar_ferramenta(Ferramenta.SEMENTES)
	
	if evento.is_action_pressed("equipar_adubo"):
		if ferramenta_atual == Ferramenta.ADUBO: GerenciadorRotina.alternar_adubo()
		else: selecionar_ferramenta(Ferramenta.ADUBO)

	# PASSO 3: Separação de interação Mouse vs Teclado/Controle
	# Interação via Clique do Mouse (Botão Esquerdo Pressionado)
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		modo_mira_mouse = true
		var posicao_clique: Vector2 = get_global_mouse_position()
		_executar_interacao_canteiro(posicao_clique)
	
	# Interação via Botão de Ação do Teclado ou Controle (acao_principal no InputMap)
	elif (evento.is_action_pressed("acao_principal") or evento.is_action_pressed("interagir")) and not (evento is InputEventMouseButton):
		modo_mira_mouse = false
		var posicao_frontal: Vector2 = _obter_posicao_alvo_frontal()
		_executar_interacao_canteiro(posicao_frontal)

## Executa a interação com o canteiro na coordenada informada (clique do mouse ou frente da personagem).
func _executar_interacao_canteiro(posicao_alvo: Vector2) -> void:
	var nome_ferramenta: String = _obter_nome_ferramenta(ferramenta_atual)
	print("[Vale da Aurora] Ação executada com: %s | Alvo global: %s" % [nome_ferramenta, posicao_alvo])
	
	var canteiro = get_tree().get_first_node_in_group("canteiros")
	if canteiro and canteiro.has_method("interagir_com_celula"):
		var dados_semente: DadosPlantacao = obter_dados_semente_atual() if ferramenta_atual == Ferramenta.SEMENTES else semente_selecionada
		canteiro.interagir_com_celula(posicao_alvo, ferramenta_atual, dados_semente)
	else:
		print("[Vale da Aurora] Nenhum canteiro ativo encontrado no grupo 'canteiros'.")

## Retorna a posição do alvo frontal à frente da Aurora
func _obter_posicao_alvo_frontal() -> Vector2:
	if raio_interacao:
		return raio_interacao.to_global(raio_interacao.target_position)
	return global_position + (direcao_olhar * 20.0)

## Retorna a posição do alvo atual (mouse ou frente da Aurora conforme o último input)
func _obter_posicao_alvo_atual() -> Vector2:
	if modo_mira_mouse:
		return get_global_mouse_position()
	return _obter_posicao_alvo_frontal()

## Determina a direção cardeal de maior intensidade a partir do vetor analógico/teclado.
func _obter_direcao_cardeal(vetor: Vector2) -> Vector2:
	if abs(vetor.x) > abs(vetor.y):
		return Vector2.RIGHT if vetor.x > 0 else Vector2.LEFT
	else:
		return Vector2.DOWN if vetor.y > 0 else Vector2.UP

## Atualiza a rotação do RayCast2D para acompanhar a direção do olhar da protagonista.
func _atualizar_direcao_olhar(nova_direcao: Vector2) -> void:
	direcao_olhar = nova_direcao
	if raio_interacao:
		# Gira o raio dinamicamente para apontar para a direção correspondente
		# (O target_position padrão é (0, 20), portanto ângulo DOWN = 0)
		raio_interacao.rotation = direcao_olhar.angle() - (PI / 2.0)

## Atualiza os estados de animação (andar e parada) de acordo com o movimento e olhar.
func _atualizar_animacao(movimento: Vector2) -> void:
	if not animacao or not animacao.sprite_frames:
		return
	
	var nome_animacao: String = ""
	
	if movimento != Vector2.ZERO:
		if direcao_olhar == Vector2.UP:
			nome_animacao = "andar_cima"
		elif direcao_olhar == Vector2.DOWN:
			nome_animacao = "andar_baixo"
		elif direcao_olhar == Vector2.LEFT:
			nome_animacao = "andar_esquerda"
		elif direcao_olhar == Vector2.RIGHT:
			nome_animacao = "andar_direita"
	else:
		# Estados de repouso / parada
		if direcao_olhar == Vector2.UP:
			nome_animacao = "parada_cima"
		elif direcao_olhar == Vector2.LEFT:
			nome_animacao = "parada_esquerda"
		elif direcao_olhar == Vector2.RIGHT:
			nome_animacao = "parada_direita"
		else:
			nome_animacao = "parada_baixo"
		
		# Fallback se existir apenas a animação genérica "parada" ou "ficar_parado"
		if not animacao.sprite_frames.has_animation(nome_animacao):
			if animacao.sprite_frames.has_animation("parada"):
				nome_animacao = "parada"
			elif animacao.sprite_frames.has_animation("ficar_parado"):
				nome_animacao = "ficar_parado"
	
	_tocar_animacao(nome_animacao)

## Executa a animação indicada se estiver presente no SpriteFrames.
func _tocar_animacao(nome: String) -> void:
	if animacao.sprite_frames.has_animation(nome) and animacao.animation != nome:
		animacao.play(nome)

## Converte o Enum da ferramenta para uma representação textual legível.
func _obter_nome_ferramenta(ferramenta: Ferramenta) -> String:
	match ferramenta:
		Ferramenta.ENXADA:
			return "ENXADA"
		Ferramenta.REGADOR:
			return "REGADOR"
		Ferramenta.SEMENTES:
			return "SEMENTES"
		Ferramenta.ADUBO:
			return "ADUBO"
		_:
			return "DESCONHECIDA"

## Altera a ferramenta ativa da Aurora e notifica ouvintes (como a HUD).
func selecionar_ferramenta(nova_ferramenta: Ferramenta) -> void:
	if ferramenta_atual != nova_ferramenta:
		GerenciadorAudio.tocar("escolha")
	ferramenta_atual = nova_ferramenta
	var qtd_semente: int = inventario_sementes.get(semente_atual, 0)
	ferramenta_alterada.emit(ferramenta_atual, qtd_semente)
	print("[Aurora] Ferramenta alterada para: %s (Sementes: %s x%d)" % [_obter_nome_ferramenta(ferramenta_atual), semente_atual, qtd_semente])

## Notifica a interface sobre alteração na quantidade da semente atual (ex: após plantio).
func atualizar_hud_sementes() -> void:
	var qtd_semente: int = inventario_sementes.get(semente_atual, 0)
	ferramenta_alterada.emit(ferramenta_atual, qtd_semente)

## Alterna ciclicamente entre as sementes disponíveis no inventário.
func alternar_proxima_semente() -> void:
	var chaves: Array = inventario_sementes.keys()
	var idx: int = chaves.find(semente_atual)
	if idx != -1:
		semente_atual = chaves[(idx + 1) % chaves.size()]
	else:
		semente_atual = "feijao"
	semente_selecionada = obter_dados_semente_atual()
	atualizar_hud_sementes()
	print("[Aurora] Semente selecionada alternada para: %s (restam %d)" % [semente_atual, inventario_sementes.get(semente_atual, 0)])

## Retorna o recurso DadosPlantacao correspondente à semente atual.
func obter_dados_semente_atual() -> DadosPlantacao:
	match semente_atual:
		"feijao":
			return preload("res://data/crops/FeijaoCaupi.tres")
		"mandioca":
			return preload("res://data/crops/Mandioca.tres")
		"milho":
			return preload("res://data/crops/Milho.tres")
		_:
			return preload("res://data/crops/FeijaoCaupi.tres")

## Adiciona dinheiro ao saldo da Aurora e notifica ouvintes (como o HUD).
func adicionar_dinheiro(valor: float) -> void:
	dinheiro += valor
	dinheiro_alterado.emit(dinheiro)
	print("[Aurora] Colheita vendida! +R$ %.2f | Saldo total: R$ %.2f" % [valor, dinheiro])

func _draw() -> void:
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 8, Color(0.17, 0.2, 0.1, 0.28))

	if GerenciadorRotina.tempo_ferramenta > 0:
		draw_set_transform(Vector2.ZERO)
		var alvo := direcao_olhar * 13 + Vector2(0, -7)
		draw_arc(alvo, 9, -1.5, 1.5, 8, Color("ffe5a0"), 2)
