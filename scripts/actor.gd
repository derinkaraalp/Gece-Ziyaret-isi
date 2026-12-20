extends Node3D

## A pivot rig shared by Deniz, Dr Suna and the night guard.
const MODELS = {
	"deniz": preload("res://assets/models/deniz.glb"),
	"suna": preload("res://assets/models/suna.glb"),
	"guard": preload("res://assets/models/guard.glb")
}
var parts: Dictionary = {}
var role: String
var child: bool
var stride := 0.0
var elapsed := 0.0
var crouch := 0.0
var gait := 0.0

func configure(who: String) -> void:
	role = who
	child = role == "deniz"
	var model = MODELS[who].instantiate()
	add_child(model)
	apply_palette(model)
	for part in ["Torso","Head","HipL","KneeL","FootL","ArmL","ElbowL","HipR","KneeR","FootR","ArmR","ElbowR"]:
		parts[part] = model.find_child(part,true,false)
	pose(0.0,0.0,false)

func pose(dt: float, distance: float, low: bool, reach := 0.0) -> void:
	elapsed += dt
	crouch = move_toward(crouch, float(low), dt * 5.0)
	gait = move_toward(gait, float(distance > 0.0001), dt * 9.0)
	stride += distance * (6.1 if child else 4.6)
	var cycle := sin(stride) * gait
	var length := 0.249 if child else 0.39
	var height := 0.12 + length * lerpf(1.89,1.24,crouch) - 0.027 * absf(cycle)
	var torso: Node3D = parts.Torso
	torso.position = Vector3(0,height,-0.088*crouch)
	torso.rotation = Vector3(0.015 + 0.08*gait + 0.43*crouch + 0.34*reach,0.09*cycle,0)
	parts.Head.rotation = Vector3(-0.046+0.022*sin(elapsed*2.3)-0.29*crouch+0.15*reach,0.055*sin(elapsed*1.43)-0.076*cycle,0)
	parts.Head.position.y = (0.843 if child else 1.12)+0.008*sin(elapsed*2.3)
	for side in ["L","R"]:
		var sign_x := -1.0 if side=="L" else 1.0
		var hip: Node3D = parts["Hip"+side]
		hip.position.y = height
		# Two equal segments reach a planted foot. Only the swinging foot lifts.
		var dz := sign_x * cycle * length * lerpf(0.81,0.5,crouch)
		var dy := height - 0.12 - 0.12*gait*maxf(0.0,sign_x*cos(stride))
		var bend := acos(clampf(Vector2(dy,dz).length()/(2.0*length),0.0,1.0))
		var swing := -atan2(dz,dy)
		hip.rotation.x = swing - bend
		parts["Knee"+side].rotation.x = 2.0*bend
		parts["Foot"+side].rotation.x = -bend-swing
		var hand := reach if side=="L" else 0.0
		var arm: Node3D = parts["Arm"+side]
		arm.rotation.z = sign_x*(0.195+absf(cycle)*0.13-0.1*hand)
		arm.rotation.x = -0.72 if role=="guard" else lerpf(0.56*cycle*sign_x-0.04-0.35*crouch,-0.85,hand)
		parts["Elbow"+side].rotation.x = -0.8 if role=="guard" else -0.29-0.6*crouch-0.45*hand

# Imported GLBs store the palette in linear COLOR_0 attributes.
static func apply_palette(model: Node3D) -> void:
	for part in model.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var material = part.mesh.surface_get_material(i)
			if material and part.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
				material.vertex_color_use_as_albedo=true
				material.vertex_color_is_srgb=false
