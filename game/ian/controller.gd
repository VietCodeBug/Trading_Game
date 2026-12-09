extends CharacterBody3D

@export var walk_speed := 1.65
@export var run_speed := 3.25
@onready var body: Node3D = $Model
@onready var arm: SpringArm3D = $CameraRig/Boom
@onready var camera: Camera3D = $CameraRig/Boom/Camera
@onready var pivot: Node3D = $CameraRig
var animator: AnimationPlayer
var yaw := .11
var pitch := -.105
var distance := 3.65
var orbiting := false
var clip := ""
var travel_speed := 0.0

func _ready() -> void:
	arm.add_excluded_object(get_rid())
	var boom_shape := SphereShape3D.new()
	boom_shape.radius = .13
	arm.shape = boom_shape
	arm.spring_length = distance
	pivot.top_level = true
	update_camera()
	animator = body.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if animator:
		for name_value in ["Idle","Walk","Run"]:
			if animator.has_animation(name_value):
				animator.get_animation(name_value).loop_mode = Animation.LOOP_LINEAR
	play("Idle",1.0)

func update_camera() -> void:
	pivot.global_position = global_position + Vector3.UP*1.13
	pivot.rotation = Vector3(pitch,yaw,0)

func play(next: String, rate: float) -> void:
	if not animator: return
	if next != clip:
		animator.play(next,.16)
		clip = next
	animator.speed_scale = rate

func _physics_process(delta: float) -> void:
	var steer := Input.get_vector("move_left","move_right","move_up","move_down")
	yaw += Input.get_axis("orbit_right","orbit_left")*delta*1.7
	var heading := Vector3(steer.x,0,steer.y).rotated(Vector3.UP,yaw)
	var sprint := Input.is_action_pressed("run")
	var desired := heading*(run_speed if sprint else walk_speed)
	var accel := (12.0 if steer.length_squared()>0.001 else 17.0)*delta
	var horizontal := Vector2(velocity.x,velocity.z).move_toward(Vector2(desired.x,desired.z),accel)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	velocity.y = -1.0 if is_on_floor() else maxf(velocity.y-18*delta,-18)
	move_and_slide()
	var actual := get_real_velocity()
	travel_speed = Vector2(actual.x,actual.z).length()
	if heading.length_squared()>.01:
		body.rotation.y = lerp_angle(body.rotation.y,atan2(heading.x,heading.z),1-exp(-12*delta))
	if travel_speed < .12:
		play("Idle",1.0)
	elif travel_speed < walk_speed*1.25:
		play("Walk",clampf(travel_speed/walk_speed,.60,1.4))
	else:
		play("Run",clampf(travel_speed/run_speed,.70,1.3))
	arm.spring_length = lerpf(arm.spring_length,distance,1-exp(-12*delta))
	update_camera()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			orbiting = event.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if orbiting else Input.MOUSE_MODE_VISIBLE
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(1.6,distance-.30)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(5.4,distance+.30)
	elif event is InputEventMouseMotion and orbiting:
		yaw -= event.relative.x*.005
		pitch = clampf(pitch-event.relative.y*.004,-.88,.26)
	elif event.is_action_pressed("ui_cancel"):
		release_mouse()

func release_mouse() -> void:
	orbiting = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and orbiting:
		release_mouse()

