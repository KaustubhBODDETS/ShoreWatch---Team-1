extends Control

var routes: Array = []


func set_routes(new_routes: Array) -> void:

	routes = new_routes

	queue_redraw()


func _draw() -> void:
	for route in routes:
		var start: Vector2 = route["start"]
		var points: Array = route["points"]

		var route_points: Array[Vector2] = []

		# For active ships, we want the line to flow directly through the remaining waypoints 
		# without forcing a line all the way back to the ship's live moving position if it's past the start.
		route_points.append(start)

		for point in points:
			route_points.append(point)

		# Draw lines segment by segment
		if route_points.size() >= 2:
			for i in range(route_points.size() - 1):
				var from = route_points[i]
				var to = route_points[i + 1]

				draw_dashed_line(
					from,
					to,
					Color.WHITE,
					3.0,
					8.0
				)

		# Draw waypoint circles for the remaining unreached targets
		for i in range(1, route_points.size()):
			draw_circle(
				route_points[i],
				6.0,
				Color.WHITE
			)
