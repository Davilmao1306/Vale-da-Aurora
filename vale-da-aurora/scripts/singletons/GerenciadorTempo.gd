extends Node
signal dia_encerrado
signal dia_passou(novo_dia: int)
signal horario_alterado
var dia_atual: int = 1
var minutos: int = 360
var acumulador: float = 0.0
const SEGUNDOS_POR_DEZ_MINUTOS := 7.0

func _process(delta: float) -> void:
	if not GerenciadorJogo.em_jogo:
		return
	acumulador += delta
	if acumulador >= SEGUNDOS_POR_DEZ_MINUTOS:
		acumulador -= SEGUNDOS_POR_DEZ_MINUTOS
		avancar_minutos(10)

func avancar_minutos(quantidade: int) -> void:
	minutos = mini(1560, minutos + maxi(0, quantidade))
	horario_alterado.emit()
	if minutos >= 1560 and GerenciadorJogo.em_jogo:
		GerenciadorRotina.dormir(true)

func horario() -> String:
	return "%02d:%02d" % [(minutos / 60) as int % 24, minutos % 60]

func calendario() -> String:
	var dias_semana := ["Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom"]
	return "%s · Dia %02d" % [dias_semana[(dia_atual - 1) % 7], dia_atual]

func avancar_dia() -> void:
	dia_encerrado.emit()
	dia_atual += 1
	minutos = 360
	acumulador = 0.0
	dia_passou.emit(dia_atual)
	horario_alterado.emit()
	GerenciadorJogo.call_deferred("salvar")

func definir_dia(dia: int) -> void:
	dia_atual = maxi(1, dia)
