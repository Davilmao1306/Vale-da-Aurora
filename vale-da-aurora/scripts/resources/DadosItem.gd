class_name DadosItem
extends Resource

## Recurso de dados base para itens de inventário em "Vale da Aurora".
## Utilizado para sementes, colheitas, ferramentas e insumos agrícolas.

@export var nome_item: String = ""
@export var icone: Texture2D = null
@export var descricao: String = ""
@export var acumulavel: bool = true
