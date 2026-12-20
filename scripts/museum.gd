extends Node3D

const ROOMS = [
	preload("res://assets/models/hol.glb"),
	preload("res://assets/models/koridor.glb"),
	preload("res://assets/models/gozlem.glb")
]
const FILES = ["hol","koridor","gozlem"]
const COVER = [Vector2(-6.69,-3.46),Vector2(-2.23,1.12),Vector2(2.38,5.58)]
const DESK_X := 7.54
const STOOL_X := -4.154
const WINDOW_X := 0.577
const ROPE_X := 4.346
const DOOR_X := -8.65
const CARD := Vector3(0,0.05,0.06)
var index := 0
var room: Node3D
var prop := {}
var radial := GradientTexture2D.new()
var time := 0.0
var card_light: OmniLight3D
var gate: Node3D

func _ready() -> void:
	var gradient := Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,0.20,0.55,1.0])
	gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0.57),Color(1,1,1,0.13),Color.TRANSPARENT])
	radial.gradient=gradient
	radial.fill=GradientTexture2D.FILL_RADIAL
	radial.fill_from=Vector2(0.5,0.5)
	radial.fill_to=Vector2(1.0,0.5)
	radial.width=128
	radial.height=128
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#0a1429")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#c8ceee")
	env.ambient_light_energy=0.78
	env.fog_enabled=true
	env.fog_light_color=Color("#223956")
	env.fog_light_energy=0.5
	env.fog_density=0.010
	world.environment=env
	add_child(world)
	for side in [-1,1]:
		var fill := DirectionalLight3D.new()
		fill.rotation_degrees=Vector3(-52,side*38,0)
		fill.light_color=Color("#ffe4bd") if side<0 else Color("#91e6ff")
		fill.light_energy=0.90 if side<0 else 0.62
		add_child(fill)

func lamp(at: Vector3, tint: Color, radius: float, power: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position=at
	light.light_color=tint
	light.omni_range=radius
	light.light_energy=power
	room.add_child(light)
	return light

func glow(at: Vector3, size: Vector2, tint: Color, opacity: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture=radial
	sprite.pixel_size=1.0/128.0
	sprite.position=at
	sprite.scale=Vector3(size.x,size.y,1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale=true
	mat.albedo_texture=radial
	mat.albedo_color=Color(tint,opacity)
	sprite.material_override=mat
	room.add_child(sprite)
	return sprite

func block(center: Vector3, size: Vector3, tall := true) -> void:
	var body := StaticBody3D.new()
	body.position=center
	body.collision_layer=3 if tall else 1
	var box := BoxShape3D.new()
	box.size=size
	var shape := CollisionShape3D.new()
	shape.shape=box
	body.add_child(shape)
	room.add_child(body)

func load_room(id: int) -> void:
	if room:
		remove_child(room)
		room.queue_free()
	index=id
	prop.clear()
	room=ROOMS[id].instantiate()
	add_child(room)
	preload("res://scripts/actor.gd").apply_palette(room)
	for part in ["Card","Bell","Noctiluca","Stool","Blind","File","Pulse"]:
		var item=room.find_child(part,true,false)
		if item:prop[part]=item
	var glows=JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/"+FILES[id]+".json"))
	for spec in glows:
		glow(Vector3(spec[0],spec[1],spec[2]),Vector2(spec[3],spec[4]),Color("#"+spec[5]),spec[6])
	for i in [-1,1]:
		block(Vector3(11.4*i,3,0),Vector3(1.3,6,14))
		block(Vector3(0,3,i*5.18),Vector3(26,6,1.58))
		for z in [-3.35,4.3]:
			block(Vector3(10.57*i,1,z),Vector3(1.4,2,1.55))
		for x in [2.31,6.93]:
			block(Vector3(i*x,1,4.27),Vector3(1.25,2,1.18))
		lamp(Vector3(i*6.4,2.7,-3.35),Color("#ffb15e"),5.2,1.25)
	block(Vector3(0,-0.26,0),Vector3(28,0.52,14),false)
	if id==0:
		block(Vector3(0,2.8,-3.45),Vector3(3.45,5.6,3.34))
		for i in [-1,1]:
			block(Vector3(i*3.25,0.46,-1.51),Vector3(2.66,0.92,0.20),false)
			block(Vector3(i*7.42,1,-3.31),Vector3(1.2,2,1.18))
		lamp(Vector3(0,2.65,-1.64),Color("#39eaff"),6.3,2.35)
		card_light=lamp(Vector3(0,0.33,0.11),Color("#ffcb64"),1.35,1.45)
		prop["Shine"]=glow(Vector3(0,0.18,0.08),Vector2(1.54,1.02),Color("#ffbc3f"),0.84)
		for i in 13:
			prop["Stem"+str(i)]=room.find_child("Stem"+str(i),true,false)
	elif id==1:
		for bounds in COVER:
			block(Vector3((bounds.x+bounds.y)/2,0.68,1.15),Vector3(bounds.y-bounds.x,1.36,0.85),false)
		lamp(Vector3(0,2.6,0),Color("#7febff"),6.4,1.2)
	else:
		block(Vector3(WINDOW_X,2.56,-3.65),Vector3(6.38,5.12,2.66))
		block(Vector3(DESK_X,0.55,-2.44),Vector3(2.71,1.1,1.29),false)
		lamp(Vector3(WINDOW_X,2.74,-2.15),Color("#33dfff"),5.6,1.8)
		prop.Blind.scale.y=0.51

func update(dt: float, has_card: bool, moved: bool, opened: bool, file: bool) -> void:
	time+=dt
	if index==0:
		prop.Card.visible=not has_card
		prop.Shine.visible=not has_card
		card_light.visible=not has_card
		card_light.light_energy=1.4+0.43*sin(time*3.2)
		prop.Noctiluca.position.y=3.36+0.12*sin(time*1.57)
		prop.Noctiluca.rotation.y=time*0.16
		var pulse := 1.0+0.05*sin(time*PI)
		prop.Bell.scale=Vector3(pulse,2-pulse,pulse)
		for i in 13:
			var stem=prop["Stem"+str(i)]
			stem.rotation.x=-0.15+0.155*sin(time*2.3+i*0.58)
			stem.rotation.z=0.11*sin(time*1.8+i*0.8)
	elif index==2:
		prop.Pulse.rotation=Vector3(time*0.35,time*0.39,time*0.45)
		prop.Pulse.scale=Vector3.ONE*(0.83+0.26*pow(maxf(0,sin(time*3)),6))
		prop.Blind.scale.y=move_toward(prop.Blind.scale.y,0.013 if opened else 0.51,dt*0.9)
		prop.Stool.position.x=move_toward(prop.Stool.position.x,WINDOW_X if moved else STOOL_X,dt*4.5)
		prop.File.rotation.z=move_toward(prop.File.rotation.z,2.91 if file else 0.0,dt*7)

func concealed(at: Vector3) -> bool:
	if at.z>0.56:return false
	for bounds in COVER:
		if at.x>=bounds.x and at.x<=bounds.y:return true
	return false
