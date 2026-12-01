class_name Planta
extends Node2D
@export var dados_da_cultura: DadosPlantacao
@export var fase_atual: int = 0:
	set(valor):
		fase_atual = clampi(valor, 0, obter_fase_maxima())
		if is_node_ready():
			_atualizar_textura()
var dias_secos: int = 0
var dias_crescidos: int = 0
var em_rebrota: bool = false
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	_atualizar_textura()

func obter_fase_maxima() -> int:
	return dados_da_cultura.fases_crescimento.size() - 1 if dados_da_cultura and not dados_da_cultura.fases_crescimento.is_empty() else 2

func esta_pronta_para_colheita() -> bool:
	return fase_atual >= obter_fase_maxima()

func passar_dia(irrigada: bool) -> void:
	if esta_pronta_para_colheita():
		return
	if irrigada:
		dias_secos = 0
		dias_crescidos += 1
		var duracao: int = dados_da_cultura.dias_rebrota if em_rebrota else dados_da_cultura.dias_crescimento
		fase_atual = mini(obter_fase_maxima(), dias_crescidos * obter_fase_maxima() / maxi(1, duracao) as int)
	else:
		dias_secos += 1
		# A cultura perde uma fase após ultrapassar a tolerância; não morre na demo.
		if dias_secos > dados_da_cultura.resistencia_seca:
			dias_crescidos = maxi(0, dias_crescidos - 1)
			fase_atual = maxi(0, fase_atual - 1)
	_atualizar_textura()

func _atualizar_textura() -> void:
	if not dados_da_cultura or not sprite:
		return
	if not dados_da_cultura.fases_crescimento.is_empty():
		sprite.texture = dados_da_cultura.fases_crescimento[mini(fase_atual, obter_fase_maxima())]
	sprite.modulate = Color(0.7, 0.58, 0.35) if dias_secos > dados_da_cultura.resistencia_seca else Color.WHITE
	sprite.position.y = -5
	queue_redraw()

func _draw() -> void:
	if esta_pronta_para_colheita():
		draw_circle(Vector2(6, -13), 2, Color("ffdc70"))

func iniciar_rebrota() -> void:
	em_rebrota = true
	dias_crescidos = 0
	dias_secos = 0
	fase_atual = 0
