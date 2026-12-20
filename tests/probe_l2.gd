extends SceneTree
const MainScript = preload("res://src/main.gd")

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var main = MainScript.new()
	root.add_child(main)
	for i in 10:
		await process_frame
	main.goto_level(2)
	for i in 20:
		await process_frame
	main.set_active(1, true)
	main.chars[1].position = Vector3(-3.6, 0.0, 1.1)
	await process_frame
	main.try_interact()
	for i in 120:
		await process_frame
	print("after crawl: drawer_open=", main.drawer_open, " battery.visible=", main._battery.visible, " battery_pos=", main._battery.global_position, " tray_vis=", main._drawer_tray.visible)
	main.set_active(3, true)
	main.chars[3].position = Vector3(-3.6, 0.0, 1.2)
	await process_frame
	main.try_interact()
	for i in 60:
		await process_frame
	print("after take: battery_in=", main.battery_in, " battery_pos=", main._battery.global_position, " toast=", main.last_toast)
	main.chars[3].position = Vector3(-0.67, 0.0, -0.8)
	await process_frame
	main.try_interact()
	for i in 40:
		await process_frame
	var r0: float = main._fan_blades.rotation.z
	for i in 10:
		await process_frame
	var r1: float = main._fan_blades.rotation.z
	print("conduct: circuit_on=", main.circuit_on, " fan_on=", main.fan_on, " blade_spin=", (r1 - r0), " beam_vis=", main._wind_beam.visible, " dust_emit=", main._fan_dust.emitting)
	print("metal: pos=", main.chars[3].position, " scripted=", main.chars[3].scripted_pose, " rotX=", rad_to_deg(main.chars[3].model.rotation.x), " frozen=", main.chars[3].frozen)
	print("lamp_light=", main._lamp_light.light_energy, " plug_pos=", main._plug.position)
	quit(0)
