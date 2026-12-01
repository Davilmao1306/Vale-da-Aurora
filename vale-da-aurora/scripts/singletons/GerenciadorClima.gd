extends Node

## Singleton / Autoload que gerencia os padrões climáticos e estiagem no semiárido baiano.
## Conecta-se ao ciclo de dias para simular secas, dias ensolarados e chuvas raras.

## Estados climáticos possíveis para o dia
enum TipoClima {
	ENSOLARADO,
	ESTIAGEM_SECA,
	CHUVOSO
}

## Sinal emitido quando a condição climática do dia é definida.
signal clima_alterado(novo_clima: TipoClima)

@export_category("Probabilidades Climáticas (Semiárido)")
## Probabilidade base de chuva diária (no semiárido a chuva é escassa, ex: 15%).
@export_range(0.0, 1.0) var chance_chuva: float = 0.15

## Contador de dias consecutivos sem chuva (refletindo a vulnerabilidade hídrica da região).
var dias_sem_chuva: int = 0

## Condição climática do dia atual.
var clima_atual: TipoClima = TipoClima.ENSOLARADO

func _ready() -> void:
	# Conecta-se ao sinal dia_passou do GerenciadorTempo
	var gerenciador_tempo = get_node_or_null("/root/GerenciadorTempo")
	if gerenciador_tempo and not gerenciador_tempo.dia_passou.is_connected(_ao_passar_dia):
		gerenciador_tempo.dia_passou.connect(_ao_passar_dia)
	
	_determinar_clima_do_dia()

## Chamado automaticamente ao avançar um dia no calendário.
func _ao_passar_dia(_novo_dia: int) -> void:
	_determinar_clima_do_dia()

## Realiza o cálculo estocástico do clima com base na realidade semiárida.
func _determinar_clima_do_dia() -> void:
	var sorteio: float = randf()
	
	if sorteio < chance_chuva:
		clima_atual = TipoClima.CHUVOSO
		dias_sem_chuva = 0
		print("[GerenciadorClima] Choveu no semiárido! A água reabastece a terra e as cisternas.")
	else:
		dias_sem_chuva += 1
		if dias_sem_chuva >= 3:
			clima_atual = TipoClima.ESTIAGEM_SECA
			print("[GerenciadorClima] Período de estiagem severa! Dias sem chuva: %d. Culturas vulneráveis exigem atenção." % dias_sem_chuva)
		else:
			clima_atual = TipoClima.ENSOLARADO
			print("[GerenciadorClima] Dia ensolarado típico do sertão. Irrigação consciente é fundamental.")
	
	clima_alterado.emit(clima_atual)

## Retorna a representação textual do clima atual.
func obter_nome_clima() -> String:
	match clima_atual:
		TipoClima.CHUVOSO:
			return "Chuvoso"
		TipoClima.ESTIAGEM_SECA:
			return "Estiagem Seca"
		_:
			return "Ensolarado"
