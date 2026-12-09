extends Control

const Match := preload("res://scripts/match.gd")
var state: RefCounted
var local_id := 0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#082b3a"))
	for i in range(1, 5):
		var x := size.x * i / 5.0
		var y := size.y * i / 5.0
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color("#1c4856"))
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("#1c4856"))
	if state == null:
		return
	var scale_factor := minf(size.x, size.y) / 103.0
	var origin := size * 0.5
	for island in state.islands:
		var points := PackedVector2Array()
		var owner_color: Color = Match.COLORS[island.owner]
		for point in island.coast:
			points.append(origin + point * scale_factor)
		draw_colored_polygon(points, owner_color.darkened(0.38))
		points.append(points[0])
		draw_polyline(points, owner_color, 1.5, true)
		for patch in island.fill:
			draw_circle(origin + patch * scale_factor, 2.5 * scale_factor, owner_color)
		draw_circle(origin + island.p * scale_factor, 2.2, owner_color.lightened(0.32))
	if state.players.has(local_id):
		var you: Dictionary = state.players[local_id]
		for id in state.players:
			var player: Dictionary = state.players[id]
			if player.alive and (player.team == you.team or player.team == state.pacts[you.team]):
				var dot: Vector2 = (origin + player.p * scale_factor).clamp(Vector2(5, 5), size - Vector2(5, 5))
				draw_circle(dot, 4.0 if id == local_id else 2.8, Color.WHITE)
