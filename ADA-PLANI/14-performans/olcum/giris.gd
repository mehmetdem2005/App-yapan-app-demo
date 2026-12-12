extends RefCounted
## Shared manual input schedule. Indices refer to physics updates, not video frames.
static func apply(demo: Node, tick: int) -> void:
	var walking := (tick >= 60 and tick < 144) or (tick >= 212 and tick < 296)
	demo.touch_controls.move_vector = Vector2.UP if walking else Vector2.ZERO
	if tick >= 158 and tick < 206:
		demo.apply_camera_drag(Vector2(-PI / (48 * 0.0048), 0))
