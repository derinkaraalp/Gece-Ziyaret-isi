extends CharacterBody3D

const Actor = preload("res://scripts/actor.gd")
var actor := Actor.new()
var camera := Camera3D.new()
var yaw := -1.31
var pitch := 0.205
var zoom := 1.0
var low := false
var destination: Variant
var footsteps := 0.0
signal step_taken(quiet: bool)

func _ready() -> void:
	add_child(actor)
	actor.configure("deniz")
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.77
	capsule.radius = 0.30
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	camera.name = "Omuz"
	add_child(camera)
	camera.top_level = true
	camera.current = true
	camera.near = 0.045
	camera.far = 65.0
	floor_snap_length = 0.15

func spawn(at: Vector3, facing: float) -> void:
	position = at
	velocity = Vector3.ZERO
	yaw = facing
	actor.rotation.y = yaw + PI
	low = false
	actor.crouch = 0.0
	actor.gait = 0.0
	pitch = 0.205
	zoom = 1.0
	destination = null
	follow()

func recenter() -> void:
	yaw = actor.rotation.y - PI
	zoom = 1.0
	pitch = 0.205

func orbit(motion: Vector2) -> void:
	yaw -= motion.x * 0.0056
	pitch = clampf(pitch + motion.y*0.004,-0.08,0.90)

func follow() -> void:
	var portrait := get_viewport().get_visible_rect().size.aspect() < 0.87
	camera.fov = 72.0 if portrait else 61.0
	var pivot := global_position + Vector3.UP*((1.39 if portrait else 1.64)-0.29*actor.crouch)
	var back := Vector3(sin(yaw),0,cos(yaw))
	var focus := pivot + Vector3(back.z,0,-back.x)*(0.5 if portrait else 0.86)
	var eye := focus + (back*cos(pitch)+Vector3.UP*sin(pitch))*(4.72 if portrait else 4.55)*zoom
	# Only tall scenery blocks the camera. The low hiding cabinets stay in shot.
	var query := PhysicsRayQueryParameters3D.create(pivot,eye,2)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		var fraction := maxf(0.1,(pivot.distance_to(hit.position)-0.16)/pivot.distance_to(eye))
		eye = pivot.lerp(eye,fraction)
		focus = pivot.lerp(focus,fraction)
	camera.global_position = eye
	camera.look_at(focus)

func walk_to_pixel(pixel: Vector2) -> void:
	var floor_hit = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel))
	if floor_hit:
		destination = floor_hit

func move_player(dt: float, stick := Vector2.ZERO) -> void:
	var turn := float(Input.is_key_pressed(KEY_Q))-float(Input.is_key_pressed(KEY_R))
	yaw += turn*dt*2.05
	var raw: Vector2 = stick
	raw.x += float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	raw.y += float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var motion := Vector3(raw.x,0,raw.y).rotated(Vector3.UP,yaw)
	if motion.length_squared()>0.0:
		destination=null
	elif destination!=null:
		motion = destination - global_position
		motion.y=0.0
		if motion.length() < 0.12:
			destination=null
			motion=Vector3.ZERO
	var speed := 1.55 if low else 3.45
	velocity=motion.normalized()*speed
	velocity.y=-1.0
	var start := position
	move_and_slide()
	var dist := Vector2(position.x-start.x,position.z-start.z).length()
	if dist>0.0001:
		var heading := atan2(motion.x,motion.z)
		actor.rotation.y=lerp_angle(actor.rotation.y,heading,1.0-exp(-15.0*dt))
		footsteps+=dist
		if footsteps>0.72:
			step_taken.emit(low)
			footsteps=0.0
	elif destination!=null:
		destination=null
	actor.pose(dt,dist,low)
	follow()
