# `VehicleBuildSpec` Parity Checklist

- Fields: `vehicle_id`, `livery_id`, `paint_hex`, `paint_finish`, `plate_text`, `rim_style`, `caliper_color`, `tyre_compound`, `aero_kit`, `window_tint`, `engine_lvl`, `turbo_lvl`, `nitrous_lvl`, `suspension_lvl`, `brake_lvl`, `diff_lvl`.
- UI checks: Zero duplicate `(CC0) (CC0 4x4)` labels; dynamic `TrackConfig` track count; unique non-`UR-07` plates.
- Runtime checks: Garage turntable matches live `rally_stage.tscn` visuals and `RallyVehicleBody` specs.
