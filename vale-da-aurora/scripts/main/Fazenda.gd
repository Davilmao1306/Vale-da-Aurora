extends Node2D
## Cenário original gerado para Vale da Aurora; preserva os pontos de interação.
var iluminacao: CanvasModulate

func _ready() -> void:
	iluminacao = CanvasModulate.new()
	add_child(iluminacao)
	var cenario: Sprite2D = $Cenario
	cenario.scale = Vector2(640, 360) / cenario.texture.get_size()
	for limites in [Rect2(64, 120, 87, 45), Rect2(89, 188, 47, 35), Rect2(466, 136, 83, 30), Rect2(153, 168, 23, 18), Rect2(232, 107, 164, 8), Rect2(232, 212, 48, 10), Rect2(344, 212, 48, 10)]:
		var corpo := StaticBody2D.new()
		var colisao := CollisionShape2D.new()
		var forma := RectangleShape2D.new()
		forma.size = limites.size
		colisao.shape = forma
		colisao.position = limites.get_center()
		corpo.add_child(colisao)
		add_child(corpo)

	for i in range(2):
		var caixa := ObjetoMovel.new()
		caixa.name = "CaixaMovel%d" % i
		caixa.position = Vector2(209 if i == 0 else 438, 246)
		caixa.z_index = 2
		add_child(caixa)

var tempo_animacao: float = 0.0

func _process(delta: float) -> void:
	tempo_animacao += delta
	var minutos: int = GerenciadorTempo.minutos
	var escuro: float = clampf((minutos - 1080.0) / 360.0, 0, 1)
	iluminacao.color = Color.WHITE.lerp(Color(0.38, 0.43, 0.68), escuro)
	queue_redraw()

func _draw() -> void:
	# Placeholder de Arte: caixa de madeira em pixel art e indicação de interação.
	draw_rect(Rect2(153, 168, 23, 18), Color("4f3028"))
	draw_rect(Rect2(155, 170, 19, 14), Color("bd8348"))
	for y in [173, 177, 181]: draw_line(Vector2(155, y), Vector2(173, y), Color("80532e"))
	draw_rect(Rect2(153, 166, 23, 5), Color("e3b674"))
	draw_line(Vector2(164, 174), Vector2(164, 181), Color("fff0aa"), 2)
	draw_line(Vector2(160, 177), Vector2(164, 181), Color("fff0aa"), 2)
	draw_line(Vector2(168, 177), Vector2(164, 181), Color("fff0aa"), 2)
	var fonte: Font = load("res://assets/ui/Atkinson-Bold.ttf")
	draw_string(fonte, Vector2(140, 162), "CAIXA", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("fff2c6"))
	# Pequenos detalhes de ambiente, sem alterar colisões ou cultivo.
	for i in range(3):
		var centro := Vector2(178 + i * 120, 190 + sin(tempo_animacao * 0.6 + i) * 18)
		centro.x += sin(tempo_animacao * 0.9 + i * 2) * 12
		var abertura: float = 2.0 if sin(tempo_animacao * 9 + i) > 0 else 1.0
		draw_rect(Rect2(centro + Vector2(-abertura, -1), Vector2(abertura, 2)), Color("ffde86"))
		draw_rect(Rect2(centro + Vector2(1, -1), Vector2(abertura, 2)), Color("fff0a7"))
		draw_rect(Rect2(centro, Vector2(1, 2)), Color("795438"))
	if GerenciadorClima.clima_atual == GerenciadorClima.TipoClima.CHUVOSO:
		for i in range(55):
			var ponto := Vector2(fposmod(i * 79.0 - tempo_animacao * 30, 640), fposmod(i * 43.0 + tempo_animacao * 140, 360))
			draw_line(ponto, ponto + Vector2(-2, 6), Color(0.68, 0.85, 0.92, 0.5), 1)
