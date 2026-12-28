class_name WheelTelemetry
extends RefCounted

var compression: float = 0.0
var slip_ratio: float = 0.0
var slip_angle_rad: float = 0.0
var grounded: bool = false
var contact_point: Vector3 = Vector3.ZERO
var surface_type: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRAVEL
var angular_vel_rad_s: float = 0.0
var steer_angle_rad: float = 0.0
