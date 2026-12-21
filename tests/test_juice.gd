extends Node
## Runs every juice component once and checks that each target comes back to rest.

func _ready() -> void:
	get_tree().create_timer(10.0, true, false, true).timeout.connect(func() -> void:
		print("test_juice FAILED: timed out")
		get_tree().quit(1))
	# A failed assert ends _run early without a result, so only true counts as a pass.
	if await _run():
		print("test_juice PASSED")
		get_tree().quit()
	else:
		print("test_juice FAILED")
		get_tree().quit(1)


func _run() -> bool:
	assert(Sfx.has_id(&"ui_press") and Sfx.has_id(&"boost_start"))
	assert(ThemeDB.get_project_theme() != null)
	var button: Button = %Button
	(%Punch as Punch).play()
	assert(button.scale.x > 1.0, "a punch must show on the same frame")
	(%SquashStretch as SquashStretch).play()
	assert(button.scale.x > 1.0 and button.scale.y < 1.0)
	(%PopIn as PopIn).play()
	assert(button.scale.x < 1.0)
	await get_tree().create_timer(0.5).timeout
	assert(button.scale.is_equal_approx(Vector2.ONE), "scale effects must settle at rest")
	button.grab_focus()
	await get_tree().create_timer(0.3).timeout
	assert(button.scale.x > 1.0, "focus must be visible")
	(%Flash as Flash).play()
	assert(button.modulate != Color.WHITE)
	(%CountUp as CountUpLabel).set_value(12)
	await get_tree().create_timer(0.5).timeout
	assert(button.modulate.is_equal_approx(Color.WHITE))
	assert((%Number as Label).text == "12")
	var camera: Camera3D = %Camera
	(%ScreenShake as ScreenShake).shake(1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(camera.h_offset != 0.0 or camera.v_offset != 0.0)
	await get_tree().create_timer(0.8).timeout
	assert(camera.h_offset == 0.0 and camera.v_offset == 0.0, "shake must decay to nothing")
	(%HitPause as HitPause).play()
	assert(Engine.time_scale < 1.0 and Engine.time_scale > 0.0)
	await get_tree().create_timer(0.2, true, false, true).timeout
	assert(Engine.time_scale == 1.0, "hit pause must end")
	return true
