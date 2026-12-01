extends Node
func _ready() -> void:
	for par in [["equipar_adubo", KEY_4, JOY_BUTTON_LEFT_STICK], ["abrir_caderno", KEY_Q, -1]]:
		if not InputMap.has_action(par[0]): InputMap.add_action(par[0])
		var tecla := InputEventKey.new()
		tecla.physical_keycode = par[1]
		InputMap.action_add_event(par[0], tecla)
		if par[2] >= 0:
			var botao := InputEventJoypadButton.new()
			botao.button_index = par[2]
			InputMap.action_add_event(par[0], botao)
	var acoes := ["mover_cima", "mover_baixo", "mover_esquerda", "mover_direita"]
	var teclas := [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
	var botoes := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
	for i in range(4):
		var tecla := InputEventKey.new()
		tecla.physical_keycode = teclas[i]
		InputMap.action_add_event(acoes[i], tecla)
		var botao := InputEventJoypadButton.new()
		botao.button_index = botoes[i]
		InputMap.action_add_event(acoes[i], botao)
	for par in [["equipar_enxada", JOY_BUTTON_LEFT_SHOULDER], ["equipar_regador", JOY_BUTTON_RIGHT_SHOULDER], ["equipar_sementes", JOY_BUTTON_Y], ["passar_dia", JOY_BUTTON_RIGHT_STICK]]:
		var botao := InputEventJoypadButton.new()
		botao.button_index = par[1]
		InputMap.action_add_event(par[0], botao)
