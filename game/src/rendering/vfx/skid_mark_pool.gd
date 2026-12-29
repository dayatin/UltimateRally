class_name SkidMarkPool
extends Node3D

@export var max_marks: int = 1200

var _mmi: MultiMeshInstance3D
var _mm: MultiMesh
var _write_cursor: int = 0
var _active_count: int = 0
var _transforms: Array[Transform3D] = []


func _init(capacity: int = 1200) -> void:
	max_marks = maxi(capacity, 32)
	_setup_multimesh()


func _ready() -> void:
	if WorldOrigin != null and not WorldOrigin.origin_shifted.is_connected(_on_origin_shifted):
		WorldOrigin.origin_shifted.connect(_on_origin_shifted)


func _exit_tree() -> void:
	if WorldOrigin != null and WorldOrigin.origin_shifted.is_connected(_on_origin_shifted):
		WorldOrigin.origin_shifted.disconnect(_on_origin_shifted)


const SKID_MARK_TEX_PATH: String = "res://assets/textures/vfx/skid_mark.png"


func _setup_multimesh() -> void:
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "SkidMarksMMI"
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.visibility_range_end = 160.0
	_mmi.visibility_range_end_margin = 16.0
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.instance_count = max_marks
	_mm.visible_instance_count = 0

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.32, 0.72)
	quad.orientation = PlaneMesh.FACE_Y
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.90
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = -2
	if ResourceLoader.exists(SKID_MARK_TEX_PATH):
		mat.albedo_texture = load(SKID_MARK_TEX_PATH) as Texture2D
	quad.material = mat
	_mm.mesh = quad
	_mmi.multimesh = _mm
	add_child(_mmi)

	_transforms.resize(max_marks)
	for i: int in range(max_marks):
		_transforms[i] = Transform3D.IDENTITY


func emit_mark(
	contact_pos: Vector3,
	surface_normal: Vector3,
	travel_dir: Vector3,
	intensity: float,
	surface_type: RallyEnums.SurfaceType
) -> void:
	var n: Vector3 = surface_normal.normalized() if surface_normal.length_squared() > 1e-4 else Vector3.UP
	var fwd: Vector3 = (travel_dir - n * travel_dir.dot(n))
	fwd = fwd.normalized() if fwd.length_squared() > 1e-4 else Vector3.FORWARD
	var right: Vector3 = fwd.cross(n).normalized()
	var width_scale: float = lerpf(0.85, 1.48, clampf(intensity, 0.0, 1.0))
	var length_scale: float = lerpf(0.95, 1.18, clampf(intensity, 0.0, 1.0))
	var basis: Basis = Basis(right * width_scale, n, -fwd * length_scale)
	var xf: Transform3D = Transform3D(basis, contact_pos + n * 0.028)

	var col: Color = _surface_mark_color(surface_type)
	col.a = clampf(intensity, 0.12, 0.88)

	_transforms[_write_cursor] = xf
	_mm.set_instance_transform(_write_cursor, xf)
	_mm.set_instance_color(_write_cursor, col)

	_write_cursor = (_write_cursor + 1) % max_marks
	_active_count = mini(_active_count + 1, max_marks)
	_mm.visible_instance_count = _active_count


func _on_origin_shifted(offset: Vector3) -> void:
	for i: int in range(_active_count):
		var xf: Transform3D = _transforms[i]
		xf.origin += offset
		_transforms[i] = xf
		_mm.set_instance_transform(i, xf)


func get_active_count() -> int:
	return _active_count


func get_mark_origin(index: int) -> Vector3:
	if index < 0 or index >= _active_count:
		return Vector3.ZERO
	return _transforms[index].origin


func clear_marks() -> void:
	_write_cursor = 0
	_active_count = 0
	_mm.visible_instance_count = 0


static func _surface_mark_color(surface_type: RallyEnums.SurfaceType) -> Color:
	match surface_type:
		RallyEnums.SurfaceType.TARMAC, RallyEnums.SurfaceType.WET_TARMAC:
			return Color(0.05, 0.05, 0.055, 0.85)
		RallyEnums.SurfaceType.WOOD_BRIDGE:
			return Color(0.14, 0.11, 0.08, 0.72)
		RallyEnums.SurfaceType.GRAVEL, RallyEnums.SurfaceType.DIRT:
			return Color(0.28, 0.22, 0.15, 0.75)
		RallyEnums.SurfaceType.SLUSH:
			return Color(0.56, 0.62, 0.70, 0.68)
			return Color(0.32, 0.25, 0.18, 0.70)
		RallyEnums.SurfaceType.SAND:
			return Color(0.64, 0.46, 0.30, 0.68)
		RallyEnums.SurfaceType.VOLCANIC_ASH:
			return Color(0.14, 0.13, 0.15, 0.78)
		RallyEnums.SurfaceType.MUD:
			return Color(0.18, 0.12, 0.08, 0.82)
		RallyEnums.SurfaceType.SNOW:
			return Color(0.62, 0.70, 0.80, 0.65)
		RallyEnums.SurfaceType.ICE:
			return Color(0.75, 0.86, 0.95, 0.45)
		_:
			return Color(0.22, 0.24, 0.14, 0.60)
