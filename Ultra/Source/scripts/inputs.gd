extends RefCounted

# Physical positions keep WASD and console usable with a Cyrillic layout.
const KEYS := {
	"accelerate":[KEY_W, KEY_UP], "brake":[KEY_S,KEY_DOWN], "left":[KEY_A,KEY_LEFT], "right":[KEY_D,KEY_RIGHT],
	"handbrake":[KEY_SPACE], "shift_up":[KEY_E], "shift_down":[KEY_Q], "horn":[KEY_H], "cam_next":[KEY_C],
	"look_left":[KEY_J], "look_right":[KEY_L], "look_back":[KEY_K], "garage":[KEY_F1,KEY_TAB], "debug_panel":[KEY_F2],
	"map":[KEY_M],"respawn":[KEY_R],"console":[KEY_QUOTELEFT],"photo":[KEY_P],"rewind":[KEY_Z],
	"accept":[KEY_ENTER, KEY_KP_ENTER],"back":[KEY_ESCAPE],"prev_tab":[KEY_Q],"next_tab":[KEY_E],
	"hide_hud":[KEY_F3],"xray":[KEY_F4],"capture":[KEY_F12],"pause":[KEY_ESCAPE],"units":[KEY_U],"fullscreen":[KEY_F11],
	"lower":[KEY_CTRL],"lift":[KEY_SPACE],"fast":[KEY_SHIFT],"cancel_race":[KEY_X],"line":[KEY_N],
	"focus_near":[KEY_BRACKETLEFT],"focus_far":[KEY_BRACKETRIGHT]
}
const PADS := {
	"handbrake":JOY_BUTTON_A,"shift_up":JOY_BUTTON_X,"shift_down":JOY_BUTTON_B,
	"look_back":JOY_BUTTON_RIGHT_STICK,"horn":JOY_BUTTON_LEFT_STICK,"cam_next":JOY_BUTTON_Y,
	"garage":JOY_BUTTON_DPAD_UP,"debug_panel":JOY_BUTTON_DPAD_DOWN,"map":JOY_BUTTON_BACK,
	"respawn":JOY_BUTTON_DPAD_LEFT,"photo":JOY_BUTTON_DPAD_RIGHT,"rewind":JOY_BUTTON_LEFT_SHOULDER,
	"accept":JOY_BUTTON_A,"back":JOY_BUTTON_B,"pause":JOY_BUTTON_START,
	"next_tab":JOY_BUTTON_RIGHT_SHOULDER,"prev_tab":JOY_BUTTON_LEFT_SHOULDER,
	"lift":JOY_BUTTON_A,"lower":JOY_BUTTON_X,"capture":JOY_BUTTON_Y,"fast":JOY_BUTTON_LEFT_STICK
}

static func bind() -> void:
	for a:String in KEYS:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a,0.16)
		for code:Key in KEYS[a]:
			var k := InputEventKey.new()
			k.physical_keycode = code
			InputMap.action_add_event(a,k)
		if a in PADS:
			var b := InputEventJoypadButton.new()
			b.button_index = PADS[a]
			InputMap.action_add_event(a,b)
	for action:String in ["accelerate","brake","left","right","look_left","look_right"]:
		var j := InputEventJoypadMotion.new()
		match action:
			"accelerate": j.axis = JOY_AXIS_TRIGGER_RIGHT
			"brake": j.axis = JOY_AXIS_TRIGGER_LEFT
			"left","right": j.axis = JOY_AXIS_LEFT_X
			_: j.axis = JOY_AXIS_RIGHT_X
		j.axis_value = -1 if action.ends_with("left") else 1
		InputMap.action_add_event(action,j)
