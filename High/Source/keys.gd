extends RefCounted
static func setup():
	var actions={"race":[KEY_G,KEY_F7],"gas":[KEY_W,KEY_UP],"brake":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"hand":[KEY_SPACE],"horn":[KEY_H],"cam":[KEY_C],"garage":[KEY_TAB,KEY_F1],"map":[KEY_M],"debug":[KEY_F2],"photo":[KEY_P],"reset":[KEY_R],"menu":[KEY_ESCAPE],"upshift":[KEY_E],"downshift":[KEY_Q],"accept":[KEY_ENTER],"console":[KEY_QUOTELEFT,KEY_F3],"units":[KEY_U],"look":[KEY_V],"shot":[KEY_F12],"tune":[KEY_T],"paint":[KEY_X],"coat":[KEY_F],"next_weather":[KEY_F5],"clock":[KEY_F6],"fullscreen":[KEY_F11]}
	var buttons={"hand":JOY_BUTTON_A,"cam":JOY_BUTTON_Y,"reset":JOY_BUTTON_X,"horn":JOY_BUTTON_LEFT_STICK,"garage":JOY_BUTTON_BACK,"menu":JOY_BUTTON_START,"upshift":JOY_BUTTON_RIGHT_SHOULDER,"downshift":JOY_BUTTON_LEFT_SHOULDER,"map":JOY_BUTTON_DPAD_UP,"debug":JOY_BUTTON_DPAD_DOWN,"photo":JOY_BUTTON_DPAD_LEFT,"tune":JOY_BUTTON_DPAD_RIGHT,"look":JOY_BUTTON_RIGHT_STICK}
	for a in actions:
		InputMap.add_action(a,.12)
		for k in actions[a]:
			var e=InputEventKey.new()
			e.physical_keycode=k
			InputMap.action_add_event(a,e)
		if a in buttons:
			var b=InputEventJoypadButton.new()
			b.button_index=buttons[a]
			InputMap.action_add_event(a,b)
	for a in ["gas","brake","left","right"]:
		var j=InputEventJoypadMotion.new()
		j.axis=JOY_AXIS_TRIGGER_RIGHT if a=="gas" else (JOY_AXIS_TRIGGER_LEFT if a=="brake" else JOY_AXIS_LEFT_X)
		j.axis_value=-1. if a=="left" else 1.
		InputMap.action_add_event(a,j)
