class_name ObjetoMovel
extends RigidBody2D
var origem: Vector2
var destino: Vector2
var teleporte_pendente: bool = false
var foi_empurrado: bool = false

func _ready() -> void:
	add_to_group("objetos_moveis")
	origem = position
	gravity_scale = 0
	mass = 1.2
	linear_damp = 7
	lock_rotation = true
	var material := PhysicsMaterial.new()
	material.friction = 0.7
	material.bounce = 0.05
	physics_material_override = material
	var colisao := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(13, 12)
	colisao.shape = forma
	add_child(colisao)

func receber_empurrao(direcao: Vector2) -> void:
	apply_central_force(direcao * 150)
	foi_empurrado = true

func _integrate_forces(estado: PhysicsDirectBodyState2D) -> void:
	if teleporte_pendente:
		var transformacao := estado.transform
		transformacao.origin = destino
		estado.transform = transformacao
		estado.linear_velocity = Vector2.ZERO
		estado.angular_velocity = 0
		teleporte_pendente = false
	estado.linear_velocity = estado.linear_velocity.limit_length(48)
	var limite := estado.transform.origin.clamp(Vector2(28, 112), Vector2(610, 268))
	if limite != estado.transform.origin:
		var transformacao := estado.transform
		transformacao.origin = limite
		estado.transform = transformacao
		estado.linear_velocity = Vector2.ZERO

func _physics_process(_delta: float) -> void:
	if foi_empurrado and position.distance_to(origem) > 4:
		GerenciadorRotina.aprender("fisica", "A caixa tem massa e inércia. O atrito a faz parar quando você deixa de empurrar.")

func reiniciar() -> void:
	foi_empurrado = false
	teleportar(origem)

func teleportar(posicao: Vector2) -> void:
	destino = posicao.clamp(Vector2(28, 112), Vector2(610, 268))
	teleporte_pendente = true
	sleeping = false

func posicao_para_salvar() -> Vector2:
	return destino if teleporte_pendente else position

func _draw() -> void:
	# Placeholder de Arte: caixa móvel desenhada em pixel art.
	draw_rect(Rect2(-8, -10, 16, 16), Color("4e3024"))
	draw_rect(Rect2(-6, -8, 12, 12), Color("bb874c"))
	for y in [-5, -1, 3]: draw_line(Vector2(-6, y), Vector2(6, y), Color("7d512f"))
	draw_line(Vector2(-5, -7), Vector2(5, 3), Color("e2b477"), 2)
