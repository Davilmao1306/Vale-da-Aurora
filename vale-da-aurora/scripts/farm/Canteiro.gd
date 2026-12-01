class_name Canteiro
extends TileMapLayer
signal evento_sonoro(nome: String)

enum EstadoSolo { MATO, ARADA, MOLHADA }
const AREA := Rect2i(15, 9, 9, 5)
var estados_celulas: Dictionary = {}
var plantas_no_canteiro: Dictionary = {}
var adubos_celulas: Dictionary = {}
var marcadores_adubo: Dictionary = {}
var cena_planta := preload("res://scenes/farm/Planta.tscn")
@onready var indicador_grid: Sprite2D = $IndicadorGrid

func _ready() -> void:
	add_to_group("canteiros")
	evento_sonoro.connect(GerenciadorAudio.tocar)
	restaurar([])
	var imagem := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	imagem.fill(Color(1, 0.88, 0.45, 0.18))
	for i in range(16):
		for ponto in [Vector2i(i, 0), Vector2i(i, 15), Vector2i(0, i), Vector2i(15, i)]:
			imagem.set_pixelv(ponto, Color(1, 0.88, 0.45))
	indicador_grid.texture = ImageTexture.create_from_image(imagem)
	GerenciadorTempo.dia_encerrado.connect(_encerrar_dia)
	GerenciadorTempo.dia_passou.connect(_amanhecer)

func atualizar_indicador(alvo: Vector2) -> void:
	var coord := local_to_map(to_local(alvo))
	var aurora: Aurora = get_tree().get_first_node_in_group("aurora") as Aurora
	indicador_grid.visible = AREA.has_point(coord) and aurora.global_position.distance_to(alvo) <= 54
	indicador_grid.position = map_to_local(coord)

func interagir_com_celula(alvo: Vector2, ferramenta: int, cultura: DadosPlantacao = null) -> void:
	var coord := local_to_map(to_local(alvo))
	if not AREA.has_point(coord):
		GerenciadorJogo.avisar("Plante dentro dos canteiros cercados.")
		return
	var aurora: Aurora = get_tree().get_first_node_in_group("aurora") as Aurora
	if aurora.global_position.distance_to(to_global(map_to_local(coord))) > 54:
		GerenciadorJogo.avisar("Chegue mais perto do canteiro para cuidar dele.")
		return
	var planta: Planta = plantas_no_canteiro.get(coord) as Planta
	if planta and planta.esta_pronta_para_colheita():
		GerenciadorRotina.registrar_colheita(planta.dados_da_cultura)
		_limpar_adubo(coord)
		if planta.dados_da_cultura.dias_rebrota > 0:
			planta.iniciar_rebrota()
		else:
			plantas_no_canteiro.erase(coord)
			planta.queue_free()
		return

	var estado: int = estados_celulas[coord]
	match ferramenta:
		Aurora.Ferramenta.ENXADA:
			if planta:
				GerenciadorJogo.avisar("Esta cultura ainda está crescendo. Regue e descanse.")
			elif estado == EstadoSolo.MATO:
				if not GerenciadorRotina.usar_energia(4): return
				_definir_solo(coord, EstadoSolo.ARADA)
				evento_sonoro.emit("enxada")
				GerenciadorJogo.avisar("Solo preparado. Use [3] para escolher e plantar uma semente.")
		Aurora.Ferramenta.REGADOR:
			if estado == EstadoSolo.MATO:
				GerenciadorJogo.avisar("Prepare o solo com a enxada primeiro.")
			elif estado == EstadoSolo.MOLHADA:
				GerenciadorJogo.avisar("Solo já úmido. Economizar água faz a diferença!")
			else:
				var litros: int = planta.dados_da_cultura.necessidade_agua if planta else 2
				if GerenciadorRotina.agua_regador < litros:
					GerenciadorJogo.avisar("Regador vazio: vá à cisterna, à esquerda da roça, e use X.")
					return
				if not GerenciadorRotina.usar_energia(3): return
				if GerenciadorJogo.consumir_agua(litros):
					_definir_solo(coord, EstadoSolo.MOLHADA)
					evento_sonoro.emit("regador")
					GerenciadorJogo.avisar("Irrigação: %d L. A planta crescerá ao descansar." % litros)
		Aurora.Ferramenta.ADUBO:
			aplicar_adubo(coord)
		Aurora.Ferramenta.SEMENTES:
			if planta:
				GerenciadorJogo.avisar("Já existe uma cultura neste canteiro.")
			elif estado == EstadoSolo.MATO:
				GerenciadorJogo.avisar("Prepare o solo com [1] Enxada antes de plantar.")
			elif aurora.inventario_sementes[aurora.semente_atual] <= 0:
				GerenciadorJogo.avisar("Sem sementes desta cultura. Visite a feira [X].")
			elif cultura:
				if not GerenciadorRotina.usar_energia(1): return
				_plantar_cultura(coord, cultura)
				evento_sonoro.emit("sementes")
				aurora.inventario_sementes[aurora.semente_atual] -= 1
				aurora.atualizar_hud_sementes()
				GerenciadorJogo.avisar("%s plantada. Regue com [2] e descanse [T]." % cultura.nome_planta)

func _encerrar_dia() -> void:
	for coord in plantas_no_canteiro:
		var planta: Planta = plantas_no_canteiro[coord]
		var irrigada: bool = estados_celulas[coord] == EstadoSolo.MOLHADA
		planta.passar_dia(irrigada)
		if irrigada and adubos_celulas.has(coord):
			var manejo: Dictionary = adubos_celulas[coord]
			var adubo: DadosFertilizante = GerenciadorRotina.ADUBOS[manejo.tipo]
			manejo.noites += 1
			if not manejo.bonus and manejo.noites >= adubo.dias_para_bonus:
				manejo.bonus = true
				if not planta.esta_pronta_para_colheita(): planta.passar_dia(true)
	for coord in estados_celulas:
		if estados_celulas[coord] == EstadoSolo.MOLHADA:
			if adubos_celulas.has(coord):
				var manejo: Dictionary = adubos_celulas[coord]
				if GerenciadorRotina.ADUBOS[manejo.tipo].conserva_umidade and not manejo.retencao:
					manejo.retencao = true
					continue
			_definir_solo(coord, EstadoSolo.ARADA)

func _amanhecer(_dia: int) -> void:
	if GerenciadorClima.clima_atual == GerenciadorClima.TipoClima.CHUVOSO:
		for coord in estados_celulas:
			if estados_celulas[coord] != EstadoSolo.MATO:
				_definir_solo(coord, EstadoSolo.MOLHADA)

func _definir_solo(coord: Vector2i, estado: int) -> void:
	estados_celulas[coord] = estado
	set_cell(coord, 0, Vector2i(estado, 0))

func _plantar_cultura(coord: Vector2i, cultura: DadosPlantacao) -> Planta:
	var planta: Planta = cena_planta.instantiate() as Planta
	planta.dados_da_cultura = cultura
	planta.position = map_to_local(coord)
	add_child(planta)
	plantas_no_canteiro[coord] = planta
	return planta

func serializar() -> Array:
	var dados: Array = []
	for coord in estados_celulas:
		var celula: Dictionary = {"x": coord.x, "y": coord.y, "solo": estados_celulas[coord]}
		if adubos_celulas.has(coord): celula["adubo"] = adubos_celulas[coord].duplicate()
		if plantas_no_canteiro.has(coord):
			var planta: Planta = plantas_no_canteiro[coord]
			celula["cultura"] = planta.dados_da_cultura.resource_path
			celula["fase"] = planta.fase_atual
			celula["secos"] = planta.dias_secos
			celula["crescidos"] = planta.dias_crescidos
			celula["rebrota"] = planta.em_rebrota
		dados.append(celula)
	return dados

func restaurar(dados: Array) -> void:
	for coord in adubos_celulas.keys(): _limpar_adubo(coord)
	for planta in plantas_no_canteiro.values():
		remove_child(planta)
		planta.queue_free()
	plantas_no_canteiro.clear()
	estados_celulas.clear()
	clear()
	for x in range(AREA.position.x, AREA.end.x):
		for y in range(AREA.position.y, AREA.end.y):
			_definir_solo(Vector2i(x, y), EstadoSolo.MATO)
	for celula in dados:
		var coord := Vector2i(int(celula.x), int(celula.y))
		if not AREA.has_point(coord):
			continue
		_definir_solo(coord, int(celula.solo))
		var manejo: Dictionary = celula.get("adubo", {})
		if GerenciadorRotina.ADUBOS.has(manejo.get("tipo", "")):
			adubos_celulas[coord] = {"tipo": manejo.tipo, "noites": maxi(0, int(manejo.get("noites", 0))), "bonus": bool(manejo.get("bonus", false)), "retencao": bool(manejo.get("retencao", false))}
			_marcar_adubo(coord)
		if celula.has("cultura") and celula.cultura in ["res://data/crops/FeijaoCaupi.tres", "res://data/crops/Mandioca.tres", "res://data/crops/Milho.tres"]:
			var planta := _plantar_cultura(coord, load(celula.cultura) as DadosPlantacao)
			planta.fase_atual = int(celula.fase)
			planta.dias_secos = int(celula.secos)
			planta.dias_crescidos = int(celula.get("crescidos", planta.fase_atual * planta.dados_da_cultura.dias_crescimento / maxi(1, planta.obter_fase_maxima())))
			planta.em_rebrota = bool(celula.get("rebrota", false))

func aplicar_adubo(coord: Vector2i) -> bool:
	var aurora: Aurora = get_tree().get_first_node_in_group("aurora") as Aurora
	if not AREA.has_point(coord) or aurora.position.distance_to(to_global(map_to_local(coord))) > 54: return false
	if estados_celulas[coord] == EstadoSolo.MATO:
		GerenciadorJogo.avisar("Prepare a terra com a enxada antes de adubar.")
		return false
	if adubos_celulas.has(coord):
		GerenciadorJogo.avisar("Este ciclo já recebeu adubo. Dose extra não é mais crescimento; evite excessos.")
		return false
	if plantas_no_canteiro.has(coord) and plantas_no_canteiro[coord].esta_pronta_para_colheita(): return false
	var tipo: String = GerenciadorRotina.adubo_selecionado
	if GerenciadorRotina.estoque_adubos[tipo] <= 0:
		GerenciadorJogo.avisar("Sem este adubo. Veja os produtos e o guia na Feira.")
		return false
	if not GerenciadorRotina.usar_energia(2): return false
	GerenciadorRotina.estoque_adubos[tipo] -= 1
	adubos_celulas[coord] = {"tipo": tipo, "noites": 0, "bonus": false, "retencao": false}
	_marcar_adubo(coord)
	evento_sonoro.emit("sementes")
	GerenciadorRotina.aprender("solo", "Você cuidou do solo! Adubo fornece nutrientes; água continua necessária.")
	GerenciadorJogo.avisar("%s aplicado. Não substitui rega. Veja as diferenças em Q → Fertilizantes." % GerenciadorRotina.ADUBOS[tipo].nome)
	GerenciadorJogo.estado_alterado.emit()
	return true

func _marcar_adubo(coord: Vector2i) -> void:
	var marcador := Polygon2D.new()
	marcador.polygon = PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)])
	marcador.color = Color("84b45a") if adubos_celulas[coord].tipo == "composto" else Color("93b4e2")
	marcador.position = map_to_local(coord) + Vector2(3, -6)
	marcador.z_index = 3
	add_child(marcador)
	marcadores_adubo[coord] = marcador

func _limpar_adubo(coord: Vector2i) -> void:
	adubos_celulas.erase(coord)
	if marcadores_adubo.has(coord):
		var marcador: Node = marcadores_adubo[coord]
		remove_child(marcador)
		marcador.queue_free()
		marcadores_adubo.erase(coord)
