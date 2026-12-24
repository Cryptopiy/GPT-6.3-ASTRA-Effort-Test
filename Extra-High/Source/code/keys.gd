extends RefCounted
const CONTROLS={
"gas":[KEY_W,KEY_UP,-6],"brake":[KEY_S,KEY_DOWN,-5],"left":[KEY_A,KEY_LEFT,-1],"right":[KEY_D,KEY_RIGHT,-2],
"hand":[KEY_SPACE,0],"horn":[KEY_H,7],"fast":[KEY_SHIFT],"downgear":[KEY_Q,9],"upgear":[KEY_E,10],
"look_left":[KEY_J,-3],"look_right":[KEY_L,-4],"backview":[KEY_B,8],"camera":[KEY_C,3],"rescue":[KEY_R,2],"rewind":[KEY_Z,1],
"garage":[KEY_TAB,KEY_F1,4],"bench":[KEY_F2,6],"console":[KEY_QUOTELEFT],"worldmap":[KEY_M,11],"photo":[KEY_P,12],"shutter":[KEY_F12,13],
"hide":[KEY_F3,14],"fullscreen":[KEY_F11],"units":[KEY_U],"quality":[KEY_F4],"cancel":[KEY_ESCAPE,1],"accept":[KEY_ENTER,KEY_KP_ENTER,0],
"prev":[KEY_UP,KEY_W,11,-7],"next":[KEY_DOWN,KEY_S,12,-8],"dec":[KEY_LEFT,KEY_A,13,-1],"inc":[KEY_RIGHT,KEY_D,14,-2],
"page":[KEY_E,10],"previous_page":[KEY_Q,9],"pause_game":[KEY_ESCAPE,6],"delete":[KEY_DELETE],"focus":[KEY_F],"reset_all":[KEY_HOME]}
static func configure():
	for action in CONTROLS:
		InputMap.add_action(action,.15)
		for key in CONTROLS[action]:
			var ev
			if key<0:
				ev=InputEventJoypadMotion.new()
				ev.axis=[0,0,2,2,4,5,1,1][-key-1]
				ev.axis_value=-1 if key in [-1,-3,-7] else 1
			elif key<32:
				ev=InputEventJoypadButton.new()
				ev.button_index=key
			else:
				ev=InputEventKey.new()
				ev.physical_keycode=key
			InputMap.action_add_event(action,ev)
