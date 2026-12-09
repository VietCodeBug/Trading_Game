extends SceneTree

var errors: Array[String] = []
var stage
var ian
var image_dir := ""

func _initialize() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		image_dir = OS.get_cmdline_user_args()[0]
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	if not ok:
		errors.append(label)
		push_error(label)

func frames(count: int) -> void:
	for i in count: await physics_frame

func capture(file_name: String) -> void:
	if image_dir.is_empty(): return
	for i in 4:
		await process_frame
		await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(image_dir.path_join(file_name+".png"))==OK,"write preview")

func run() -> void:
	stage = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(stage)
	ian = stage.get_node("Ian")
	await frames(15)
	expect(ian.is_on_floor(),"Grounded spawn")
	expect(ian.animator!=null and ian.animator.has_animation("Idle") and ian.animator.has_animation("Walk") and ian.animator.has_animation("Run"),"Imported locomotion clips")
	expect(ian.clip=="Idle","Idle at rest")
	await capture("ian-apartment")
	var start: Vector3 = ian.position
	Input.action_press("move_right")
	await frames(24)
	expect(ian.clip=="Walk" and ian.position.distance_to(start)>.32,"Walk with movement input")
	Input.action_press("run")
	await frames(24)
	expect(ian.clip=="Run" and ian.travel_speed>2.5,"Run with shift")
	await capture("ian-run")
	await frames(125)
	expect(ian.position.x<4.27 and ian.position.x>3.5,"Stops at apartment wall")
	Input.action_release("run")
	Input.action_release("move_right")
	await frames(15)
	expect(ian.clip=="Idle","Blends back to idle")
	var previous: float = ian.yaw
	Input.action_press("orbit_left")
	await frames(12)
	Input.action_release("orbit_left")
	expect(absf(ian.yaw-previous)>.1,"Camera orbit")
	ian.position = Vector3(3.55,.03,-1.37)
	await frames(12)
	expect(stage.current_item==2,"Fridge proximity")
	var inspect := InputEventAction.new()
	inspect.action = "inspect"
	inspect.pressed = true
	Input.parse_input_event(inspect)
	await frames(3)
	expect(stage.detail.visible,"Inspect feedback")
	ian.position = start
	ian.body.rotation.y = 0
	ian.yaw = .16
	ian.distance = 1.75
	ian.pitch = -.03
	await frames(35)
	await capture("ian-close")
	print("IAN PLAYTEST ", "PASS" if errors.is_empty() else str(errors))
	quit(0 if errors.is_empty() else 1)

