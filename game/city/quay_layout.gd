extends RefCounted
## XZ in metres. The coast runs from the old Chartwell railing to the west
## end of the city. Its open north side joins the market and the tree walk.
const COAST := [
	Vector2(18,44), Vector2(15,44.4), Vector2(11,47.4), Vector2(10.4,52),
	Vector2(8,55.5), Vector2(4,57), Vector2(-2,57), Vector2(-8,55),
	Vector2(-15,50), Vector2(-19,48), Vector2(-23,47.5), Vector2(-28,48.8),
	Vector2(-31,51), Vector2(-33,54), Vector2(-33,64), Vector2(-29,64),
	Vector2(-29,68), Vector2(-39,68), Vector2(-39,64), Vector2(-37,64),
	Vector2(-37,53), Vector2(-41,51), Vector2(-44,47), Vector2(-45,42),
	Vector2(-44,38), Vector2(-41,34), Vector2(-36,30),
]
const EAST := Vector2(25,32)
const WEST := Vector2(-25,32)
const FONT := Vector2(-35,39)
const STAND := Vector2(1.5,51.2)
const PALMS := [
	Vector2(14,40.8), Vector2(9,47), Vector2(6,54), Vector2(-4.5,54.5),
	Vector2(-9,51.8), Vector2(-13,41), Vector2(-18,46.4), Vector2(-27,46.5),
	Vector2(-31.5,36), Vector2(-39,48.5), Vector2(-29,31.7), Vector2(-21,32.4),
]
const PATHS := [
	[EAST, Vector2(25,35), Vector2(25,38), Vector2(25,42), Vector2(21,42.55),
		Vector2(16,42.5), Vector2(11,43), Vector2(6,44.3), Vector2(1.5,45),
		Vector2(-5,45), Vector2(-12,44), Vector2(-19,42.6), Vector2(-27,42),
		Vector2(-31,44.5), Vector2(-35,47), Vector2(-35,54), Vector2(-35,64), Vector2(-35,66)],
	[WEST, Vector2(-25,36), Vector2(-27,42)],
	[Vector2(-31,44.5), Vector2(-31,40), Vector2(-31.8,37.18), Vector2(-35,35.42),
		Vector2(-38.7,37), Vector2(-38.7,43.7), Vector2(-37.6,45.25), Vector2(-35,47)],
	[Vector2(1.5,45), STAND],
	[Vector2(1.5,45), Vector2(0,41.5)],
	[Vector2(25,35), Vector2(30.5,35)],
	[EAST, Vector2(22.5,33.4)],
	[Vector2(25,42), Vector2(26,42)],
]
const STOPS := {
	"hall": ["MAP_ARCADE",Vector2(0,41.5)],
	"bandstand": ["MAP_STAGE",STAND],
	"garden": ["MAP_GARDEN",Vector2(-31,40)],
	"jetty": ["MAP_JETTY",Vector2(-35,66)],
}

static var graph := AStar2D.new()


static func outline() -> PackedVector2Array:
	var shape := PackedVector2Array(COAST)
	shape.append_array(PackedVector2Array([Vector2(34,30), Vector2(34,44)]))
	return shape


static func _node(p: Vector2) -> int:
	var existing := graph.get_closest_point(p)
	if existing >= 0 and graph.get_point_position(existing) == p:
		return existing
	var id := graph.get_available_point_id()
	graph.add_point(id,p)
	return id


static func _network() -> AStar2D:
	if graph.get_point_count() == 0:
		for line in PATHS:
			for i in range(1,line.size()):
				graph.connect_points(_node(line[i-1]),_node(line[i]))
	return graph


static func snap(p: Vector2) -> Vector2:
	# Custom pins on roofs or water belong on the nearest pedestrian path.
	return _network().get_closest_position_in_segment(p)


static func route(start: Vector2, end: Vector2) -> PackedVector2Array:
	var net := _network()
	var path := net.get_point_path(net.get_closest_point(start),net.get_closest_point(end))
	# Skip the nearest junction when already partway down that edge.
	if path.size() >= 2 and start.distance_to(path[1]) <= path[0].distance_to(path[1]):
		path.remove_at(0)
	if path.size() >= 2 and end.distance_to(path[-2]) <= path[-1].distance_to(path[-2]):
		path.remove_at(path.size()-1)
	if path.is_empty() or path[0] != start:
		path.insert(0,start)
	if path[-1] != end:
		path.append(end)
	return path
