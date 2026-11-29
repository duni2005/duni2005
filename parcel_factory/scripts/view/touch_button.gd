extends Button
## 멀티터치 버튼: 다른 손가락이 조이스틱을 잡고 있어도 눌려요.
## Godot는 첫 번째 손가락만 마우스로 흉내 내서 보통 Button은 두 번째 손가락을 못 받아요.
## 그래서 진짜 터치(ScreenTouch)는 여기서 직접 받고, 터치에서 흉내 낸 마우스(DEVICE_ID_EMULATION)는 버려요.
## PC 마우스는 보통 Button 그대로 (마우스에서 흉내 낸 터치도 버려요).

const DOWN_TINT := Color(0.78, 0.78, 0.78)   # 터치로 누르는 동안 살짝 어둡게

var _touch := -2   # 누르고 있는 손가락 (-2 = 없음)


func _gui_input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION and (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):
		accept_event()
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and _touch == -2 and not disabled:
			_touch = t.index
			self_modulate = DOWN_TINT
		elif not t.pressed and t.index == _touch:
			_touch = -2
			self_modulate = Color.WHITE
			if not disabled and Rect2(Vector2.ZERO, size).has_point(t.position):
				if toggle_mode:
					button_pressed = not button_pressed
				pressed.emit()
		accept_event()
	elif e is InputEventScreenDrag:
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_touch = -2
		self_modulate = Color.WHITE
