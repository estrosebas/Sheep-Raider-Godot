extends RefCounted
# Short visibility routes around live sheep, retaining Sam's terrain checks.
const CLEARANCE = 1.1
const WAYPOINT_RADIUS = 1.22

static func route(guard: OriginalSam, destination: Vector3) -> PackedVector3Array:
	var obstacles: Array[Vector3] = []
	for sheep in guard.get_tree().get_nodes_in_group("sheep_targets"):
		if sheep.get_world_3d() != guard.get_world_3d() or sheep.collision_layer == 0 or not sheep.is_visible_in_tree():
			continue
		var point: Vector3 = sheep.global_position
		if absf(point.y - guard.global_position.y) > 1.5 or point.distance_to(destination) < .3:
			continue
		obstacles.append(point)
	if clear_segment(guard.global_position, destination, obstacles):
		return PackedVector3Array([destination])
	var graph = AStar3D.new()
	graph.add_point(0, guard.global_position)
	graph.add_point(1, destination)
	for center in obstacles:
		if center.distance_to(guard.global_position) > 12:
			continue
		for index in range(8):
			var angle = TAU * index / 8
			var point = center + Vector3(cos(angle), 0, sin(angle)) * WAYPOINT_RADIUS
			if not guard.rules.authorized.is_empty() and not OriginalSam.contains(point, guard.rules.authorized, false):
				continue
			if not clear_segment(point, point, obstacles):
				continue
			graph.add_point(graph.get_point_count(), point)
	var ids = graph.get_point_ids()
	for a in ids:
		for b in ids:
			if b <= a:
				continue
			var start = graph.get_point_position(a)
			var end = graph.get_point_position(b)
			if not clear_segment(start, end, obstacles):
				continue
			graph.connect_points(a, b)
	# Check terrain only on candidate paths, avoiding body sweeps for every
	# possible edge in the flock. Invalid edges are removed before searching again.
	for attempt in range(32):
		var route_ids = graph.get_id_path(0, 1)
		if route_ids.is_empty():
			break
		var valid = true
		for index in range(route_ids.size()-1):
			var a = route_ids[index]
			var b = route_ids[index+1]
			if not guard._clear_move(graph.get_point_position(a), graph.get_point_position(b)):
				graph.disconnect_points(a,b)
				valid = false
				break
		if valid:
			var result = graph.get_point_path(0, 1)
			result.remove_at(0)
			return result
	return PackedVector3Array()

static func clear_segment(start: Vector3, end: Vector3, obstacles: Array[Vector3]) -> bool:
	var a = Vector2(start.x, start.z)
	var b = Vector2(end.x, end.z)
	for center in obstacles:
		var obstacle = Vector2(center.x, center.z)
		var closest = Geometry2D.get_closest_point_to_segment(obstacle, a, b)
		if closest.distance_to(obstacle) < CLEARANCE:
			# Permit an already touching guard to step away from an overlapping sheep.
			if a.distance_to(obstacle) < CLEARANCE and b.distance_to(obstacle) > a.distance_to(obstacle) and (b-a).dot(a-obstacle) >= 0:
				continue
			return false
	return true
