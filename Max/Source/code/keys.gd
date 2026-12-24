extends RefCounted
const keys={
	"gas":[KEY_W,KEY_UP],"brake":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"hand":[KEY_SPACE],
	"menu":[KEY_TAB,KEY_F1],"bench":[KEY_F2],"map":[KEY_M],"photo":[KEY_P],"screen":[KEY_F12],"toggle":[KEY_QUOTELEFT,KEY_ASCIITILDE],
	"look":[],"rear":[KEY_B],"switch":[KEY_C],"horn":[KEY_H],"light":[KEY_L],"respawn":[KEY_R],
	"higher":[KEY_E],"lower":[KEY_Q],"raise":[KEY_E],"back":[KEY_ESCAPE],"choose":[KEY_ENTER,KEY_KP_ENTER],
	"units":[KEY_U],"info":[KEY_F3],"hide":[KEY_F4],"rewind":[KEY_Z],"full":[KEY_F11],"focus":[KEY_F],"resetmap":[KEY_DELETE],
	"lookup":[],"lookdown":[],"lookleft":[],"lookright":[],"paint_tab":[KEY_2],"cars_tab":[KEY_1],"upgrade_tab":[KEY_3],"tune_tab":[KEY_4],
	"prev":[KEY_PAGEUP],"next":[KEY_PAGEDOWN],"quick":[KEY_X],"lapse":[KEY_T],"weather":[KEY_G],"vol":[KEY_V],"auto":[KEY_J]}
const pad={"hand":JOY_BUTTON_A,"menu":JOY_BUTTON_START,"back":JOY_BUTTON_B,"switch":JOY_BUTTON_Y,"respawn":JOY_BUTTON_X,"higher":JOY_BUTTON_RIGHT_SHOULDER,"lower":JOY_BUTTON_LEFT_SHOULDER,"map":JOY_BUTTON_BACK,"horn":JOY_BUTTON_LEFT_STICK,"rear":JOY_BUTTON_RIGHT_STICK,"choose":JOY_BUTTON_A,"left":JOY_BUTTON_DPAD_LEFT,"right":JOY_BUTTON_DPAD_RIGHT,"gas":JOY_BUTTON_DPAD_UP,"brake":JOY_BUTTON_DPAD_DOWN,"prev":JOY_BUTTON_LEFT_SHOULDER,"next":JOY_BUTTON_RIGHT_SHOULDER,"rewind":JOY_BUTTON_B}
static func bind()->void:
	for act in keys:
		if InputMap.has_action(act):continue
		InputMap.add_action(act,.14)
		for k in keys[act]:
			var e:=InputEventKey.new()
			e.physical_keycode=k
			InputMap.action_add_event(act,e)
		if pad.has(act):
			var e:=InputEventJoypadButton.new()
			e.button_index=pad[act]
			InputMap.action_add_event(act,e)
	for pair in [["gas",5,1],["brake",4,1],["left",0,-1],["right",0,1],["lookleft",2,-1],["lookright",2,1],["lookup",3,-1],["lookdown",3,1]]:
		var e:=InputEventJoypadMotion.new()
		e.axis=pair[1]
		e.axis_value=pair[2]
		InputMap.action_add_event(pair[0],e)
	var right:=InputEventMouseButton.new()
	right.button_index=MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("look",right)
