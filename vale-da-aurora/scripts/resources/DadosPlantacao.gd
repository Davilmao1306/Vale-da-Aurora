class_name DadosPlantacao
extends Resource

## Recurso de dados para culturas agrícolas em "Vale da Aurora".
## Define parâmetros de cultivo, custo, venda e resiliência hídrica no semiárido baiano.

@export_category("Identificação e Economia")
## Nome popular ou comercial da cultura agrícola.
@export var nome_planta: String = ""
## Custo para adquirir a semente ou muda (em moedas do jogo).
@export var custo_semente: float = 0.0
## Preço de venda da colheita no mercado/feira local.
@export var preco_venda: float = 15.0

@export_category("Fases Visuais")
## Sequência de texturas para cada estágio de crescimento da planta (da semente à colheita).
@export var fases_crescimento: Array[Texture2D] = []

@export_category("Manejo Hídrico e Clima")
## Exigência diária de irrigação (escala de 1 a 5, onde 1 é muito baixa e 5 é altíssima).
@export var necessidade_agua: int = 0
## Capacidade de tolerar períodos de estiagem/veranico (escala de 1 a 10, onde 10 é máxima resiliência).
@export var resistencia_seca: int = 0
## Lista de estações do ano favoráveis para o plantio e desenvolvimento desta cultura.
@export var estacoes_adequadas: Array[String] = []

@export var dias_crescimento: int = 4
@export var dias_rebrota: int = 0
