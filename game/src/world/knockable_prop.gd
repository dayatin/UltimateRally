class_name KnockableProp
extends RigidBody3D

## S2.3.3 — Lightweight knockable roadside rally props (cones, bollards, fences, hay bales).
## Starts sleeping for zero idle CPU cost; wakes & tumbles cleanly upon vehicle contact.

signal prop_knocked(prop_kind: StringName, impact_speed: float)

const VALID_KINDS: Array[StringName] = [&"cone", &"bollard", &"fence", &"hay_bale"]

@export var prop_kind: StringName = &"cone"
var is_knocked: bool = false


static func create_prop(kind: StringName, world_pos: Vector3, yaw_rad: float = 0.0) -> KnockableProp:
	var k: StringName = kind if kind in VALID_KINDS else &"cone"
	var prop: KnockableProp = KnockableProp.new()
	prop.prop_kind = k
	prop.name = "Knockable_%s" % String(k)
	prop.position = world_pos
	prop.rotation.y = yaw_rad
	prop.sleeping = true
	prop.contact_monitor = true
	prop.max_contacts_reported = 2
	prop.linear_damp = 0.25
	prop.angular_damp = 0.35

	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var col: CollisionShape3D = CollisionShape3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.roughness = 0.78

	match k:
		&"cone":
			prop.mass = 6.0
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = 0.06
			cyl.bottom_radius = 0.22
			cyl.height = 0.68
			cyl.radial_segments = 8
			mat.albedo_color = Color(0.92, 0.32, 0.06)
			mi.mesh = cyl
			mi.position = Vector3(0.0, 0.34, 0.0)
			var cs: CylinderShape3D = CylinderShape3D.new()
			cs.radius = 0.22
			cs.height = 0.68
			col.shape = cs
			col.position = Vector3(0.0, 0.34, 0.0)
		&"bollard":
			prop.mass = 12.0
			var bcyl: CylinderMesh = CylinderMesh.new()
			bcyl.top_radius = 0.09
			bcyl.bottom_radius = 0.11
			bcyl.height = 0.92
			bcyl.radial_segments = 8
			mat.albedo_color = Color(0.86, 0.86, 0.84)
			mi.mesh = bcyl
			mi.position = Vector3(0.0, 0.46, 0.0)
			var bcs: CylinderShape3D = CylinderShape3D.new()
			bcs.radius = 0.11
			bcs.height = 0.92
			col.shape = bcs
			col.position = Vector3(0.0, 0.46, 0.0)
		&"fence":
			prop.mass = 22.0
			var fbox: BoxMesh = BoxMesh.new()
			fbox.size = Vector3(2.4, 1.05, 0.14)
			mat.albedo_color = Color(0.56, 0.40, 0.24)
			mi.mesh = fbox
			mi.position = Vector3(0.0, 0.525, 0.0)
			var fcs: BoxShape3D = BoxShape3D.new()
			fcs.size = Vector3(2.4, 1.05, 0.14)
			col.shape = fcs
			col.position = Vector3(0.0, 0.525, 0.0)
		_: # &"hay_bale"
			prop.mass = 45.0
			var hbox: BoxMesh = BoxMesh.new()
			hbox.size = Vector3(1.25, 0.78, 0.82)
			mat.albedo_color = Color(0.74, 0.62, 0.32)
			mi.mesh = hbox
			mi.position = Vector3(0.0, 0.39, 0.0)
			var hcs: BoxShape3D = BoxShape3D.new()
			hcs.size = Vector3(1.25, 0.78, 0.82)
			col.shape = hcs
			col.position = Vector3(0.0, 0.39, 0.0)

	mi.material_override = mat
	prop.add_child(mi)
	prop.add_child(col)
	prop.body_entered.connect(prop._on_body_entered)
	return prop


func apply_knock_impulse(impact_vel: Vector3) -> void:
	sleeping = false
	is_knocked = true
	var spd: float = impact_vel.length()
	var dir: Vector3 = impact_vel.normalized() if spd > 0.01 else Vector3.FORWARD
	apply_central_impulse((dir + Vector3(0.0, 0.42, 0.0)).normalized() * mass * clampf(spd * 0.55, 4.0, 18.0))
	apply_torque_impulse(Vector3(1.0, 0.4, -0.8).normalized() * mass * 2.2)
	prop_knocked.emit(prop_kind, spd)


func _on_body_entered(body: Node) -> void:
	if is_knocked:
		return
	var rb: RigidBody3D = body as RigidBody3D
	if rb != null and rb.linear_velocity.length() > 1.5:
		apply_knock_impulse(rb.linear_velocity)
