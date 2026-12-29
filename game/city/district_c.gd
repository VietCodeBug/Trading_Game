extends Node3D
## East port. All mesh, collision and navigation coordinates use Godot world metres.
const PLAN := preload("res://game/city/east_port.json")
const MODEL := preload("res://game/assets/harbor/east_port.glb")
const DETAIL := preload("res://game/assets/harbor/port_detail.glb")
const FITTINGS := preload("res://game/city/port_detail.json")
const GATE := Vector3(76, .18, 3.7)
const STOPS := {
	"port_gate": ["Cổng cảng", Vector2(76, 3.7)],
	"port_yard": ["Sân khui container", Vector2(104, 3.7)],
	"port_coffee": ["LIQUIDITY", Vector2(81, 17.4)],
	"port_ferry": ["Bến phà", Vector2(103, -41)],
	"port_dock": ["Ụ tàu hàng", Vector2(136, 22)],
}
var city: DistrictAWorld


static func points(list: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in list:
		result.append(Vector2(p[0],p[1]))
	return result


func build(world: DistrictAWorld) -> void:
	name = "DistrictC"
	city = world
	city.add_child(self)
	var model := MODEL.instantiate()
	add_child(model)
	var pavement := ShaderMaterial.new()
	pavement.shader = preload("res://game/assets/harbor/port_surface.gdshader")
	pavement.set_shader_parameter("aggregate",preload("res://game/assets/district_a/textures/sidewalk_albedo.png"))
	var timber := pavement.duplicate() as ShaderMaterial
	timber.set_shader_parameter("wood",true)
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		match part.name:
			"CafeWindows":
				var glass := city._mat(Color(.24,.58,.68,.29),.16,.15)
				glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				part.material_override = glass
			"PortRoad": part.material_override = city._asphalt_mat
			"PortPaving","PortWalk": part.material_override = pavement
			"Boardwalk": part.material_override = timber
			_: part.material_override = city._quay_paint
		if part.name == &"PortPalm":
			_plant(part.mesh)
			part.queue_free()
	_install_details()
	_install_collision()
	for p in [Vector2(152,12.5),Vector2(72,-12.1),Vector2(77.9,-20.3),Vector2(117.8,-25.89),Vector2(103.3,21)]:
		city._spawn_glb_object(city.GLB_TREES,"TreeUrbanOak",self,Vector3(p.x,.54,p.y),p.x*13.,Vector3.ONE*.78)
		city._add_collider_cylinder(self,"Trunk",Vector3(p.x,1.9,p.y),.42,3.8)
	# Water and lamps share the existing sky, weather and clock.
	city._box(self,"EastBay",Vector3(0,-.14,-188),Vector3(980,.012,444),city.district_b.sea,false)
	city._box(self,"SkylineWharf",Vector3(43,-.31,35),Vector3(14,.87,13.5),city._mat(Color("#826853"),.84,0.),false)
	# One pool of light per shelter. The small bulbs share a single emissive batch.
	for p in PLAN.data.lights + [[103.2, 2.85, 26.2], [103., 3.15, -40.1], [109., 3.96, .4]]:
		if p[1] > 4.:
			city._cyl(self,"Lantern",Vector3(p[0],5.12,p[2]),.29,.47,city.district_b.quay_caps)
		var lamp := city._add_omni_light(self,"PierLamp",Vector3(p[0],p[1],p[2]),Color("#ffbe71"),0.,8.)
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 29.
		lamp.distance_fade_length = 9.
		city._street_lights.append(lamp)
	_sign("L I Q U I D I T Y",Vector3(84.5,4.086,17.943),180.,.127)
	_sign("07",Vector3(72.821,2.46,10.67),90.,.29)
	for i in 3:
		_sign("0%d" % (i+1),Vector3(106.84 if i!=1 else 108.84,2.21,-5+i*6-.57),-90.,.062)
	for id in STOPS:
		var entry: Array = STOPS[id]
		city.minimap_landmarks.append({"id":id, "name":entry[0], "short":entry[0],
			"pos":Vector3(entry[1].x,.18,entry[1].y), "color":Color("#f9bc58"), "type":"port"})
	var ferry := city._quay_model("PilotBoat",self,Vector3(94,.15,-41))
	ferry.rotation.y = PI*.5
	ferry.scale = Vector3.ONE*1.55


func _plant(mesh: Mesh) -> void:
	var trees := []
	for i in PLAN.data.trees.size():
		var p: Array = PLAN.data.trees[i]
		trees.append([p[0], .10, p[1], -i*2.4, p[2]])
	_batch("ShorePalms", mesh, trees, city._quay_paint)


func _install_details() -> void:
	var kit := DETAIL.instantiate()
	add_child(kit)
	for part: MeshInstance3D in kit.find_children("*", "MeshInstance3D", true, false):
		var key := str(part.name)
		if FITTINGS.data.batches.has(key):
			var paint: Material = city.district_b.quay_caps if key == "Festoon" else city._quay_paint
			_batch(key, part.mesh, FITTINGS.data.batches[key], paint)
			part.queue_free()
		else:
			part.material_override = city._quay_paint


# Shared meshes use [world x, height, world z, X-to-Z yaw, uniform scale].
func _batch(key: String, mesh: Mesh, placements: Array, paint: Material) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = placements.size()
	for i in batch.instance_count:
		var p: Array = placements[i]
		var axes := Basis(Vector3.UP, -float(p[3])).scaled(Vector3.ONE * p[4])
		batch.set_instance_transform(i, Transform3D(axes, Vector3(p[0], p[1], p[2])))
	var group := MultiMeshInstance3D.new()
	group.name = key
	group.multimesh = batch
	group.material_override = paint
	if key == "Festoon":
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(group)


func _install_collision() -> void:
	# Flat walkable faces, with no bumps at painted lines or individual paving joints.
	for key in ["coast","link"]:
		var poly := points(PLAN.data[key])
		var tris := Geometry2D.triangulate_polygon(poly)
		var faces := PackedVector3Array()
		for index in tris:
			faces.append(Vector3(poly[index].x,.18 if key=="coast" else .161,poly[index].y))
		var mesh := ConcavePolygonShape3D.new()
		mesh.backface_collision = true
		mesh.set_faces(faces)
		var collider := CollisionShape3D.new()
		collider.shape = mesh
		var body := StaticBody3D.new()
		body.name = key
		add_child(body)
		body.add_child(collider)
	var bridge := city._add_collider_box(self,"BridgeDeck",Vector3(48.25,-.005,0),Vector3(24.63,.2,8.66))
	bridge.rotation.z = atan2(.167,24.5)
	for z in [-4.26,4.26]:
		city._add_collider_box(self,"BridgeRail",Vector3(48.25,1.9,z),Vector3(24.65,4,.29))
	for p in PLAN.data.obstacles + FITTINGS.data.obstacles:
		var obstacle := city._add_collider_box(self,"PortSolid",Vector3(p[0],p[4]*.5,p[1]),Vector3(p[2],p[4],p[3]))
		obstacle.rotation.y = -float(p[5])


func _sign(caption: String, pos: Vector3, yaw: float, scale_factor: float) -> void:
	var letters := city._label3d(caption,96,Color("#fff2c6"),false)
	letters.outline_size = 0
	letters.pixel_size = scale_factor*.05
	letters.position = pos
	letters.rotation_degrees.y = yaw
	add_child(letters)


# One set of pedestrian segments feeds the notebook, radar and GPS. Keep the
# truck lane out of AStar and join the ferry at the painted crossing only.
static var graph := AStar2D.new()
static var trails: Array[PackedVector2Array] = []
static var streets: Array[PackedVector2Array] = []
static var coast := PackedVector2Array()
static var link := PackedVector2Array()


static func contains(p: Vector2) -> bool:
	return p.x > 36. or (p.x > 34. and p.y > 40.)


static func _node(p: Vector2) -> int:
	var id := graph.get_closest_point(p)
	if id >= 0 and graph.get_point_position(id).is_equal_approx(p):
		return id
	id = graph.get_available_point_id()
	graph.add_point(id,p)
	return id


static func prepare_chart() -> void:
	if graph.get_point_count() > 0:
		return
	coast = points(PLAN.data.coast)
	link = points(PLAN.data.link)
	for line in PLAN.data.streets:
		streets.append(points(line))
	for key in ["bridge","shore","loop","yard","cafe","promenade","ferry","west_lane"]:
		var trail := points(PLAN.data[key])
		# Insert junctions on long straight sections without moving the path.
		if key == "loop":
			trail.insert(5,Vector2(103,-10.9))
		elif key == "ferry":
			trail.insert(1,Vector2(103,-20.9))
		elif key == "shore":
			trail.insert(trail.size()-1,Vector2(76,17.4))
			trail.insert(trail.size()-1,Vector2(76,11))
		trails.append(trail)
		for i in range(1,trail.size()):
			var a := _node(trail[i-1])
			var b := _node(trail[i])
			if not graph.are_points_connected(a,b):
				graph.connect_points(a,b)


# The trees at the SW crossing and outside Big Al stand on the painted
# centreline in the 2D plan. Follow the open side of each pavement instead.
static func approach(start: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array([start])
	var x := start.x
	if start.y < -1.:
		var crossing := -5.15 if x < 0. else 4.95
		if x < 0.:
			path.append(Vector2(minf(x,crossing),-5.85))
			path.append(Vector2(crossing,-5.85))
		else:
			path.append(Vector2(maxf(x,crossing),-4.65))
			path.append(Vector2(crossing,-4.65))
		x = crossing
	if x < 8.7:
		path.append(Vector2(x,5.8))
		path.append(Vector2(8.7,5.8))
	if x < 30.6:
		path.append(Vector2(maxf(x,11.),7.87))
		path.append(Vector2(30.6,7.87))
	path.append(Vector2(32,4.7))
	return path


static func route(start: Vector2, end: Vector2) -> PackedVector2Array:
	prepare_chart()
	var path := graph.get_point_path(graph.get_closest_point(start),graph.get_closest_point(end))
	if path.size()>1 and start.distance_to(path[1]) < path[0].distance_to(path[1]):
		path.remove_at(0)
	if path.size()>1 and end.distance_to(path[-2]) < path[-1].distance_to(path[-2]):
		path.remove_at(path.size()-1)
	if path[0]!=start:
		path.insert(0,start)
	if path[-1]!=end:
		path.append(end)
	return path


static func chart(canvas: Control, transform: Transform2D, scale_m: float) -> void:
	prepare_chart()
	for shape in [coast,link]:
		var edge: PackedVector2Array = transform * shape
		canvas.draw_colored_polygon(edge,Color("#dac199"))
		edge.append(edge[0])
		canvas.draw_polyline(edge,Color("#ad7747"),1.4,true)
	canvas.draw_line(transform*Vector2(36,0),transform*Vector2(61,0),Color("#cbc4ad"),8.7*scale_m)
	for street in streets:
		var road := transform*street
		canvas.draw_polyline(road,Color("#44525e"),scale_m*5.72,true)
		canvas.draw_polyline(road,Color("#d5b175"),1.,true)
	for trail in trails:
		canvas.draw_polyline(transform*trail,Color("#fff0c8"),scale_m*1.85,true)
	for site in [[68,10.7,9,13,"#566875"],[84.5,23,12,8,"#177873"],[89.5,-25,12,5,"#bb6039"],
			[105,1,26,20,"#bc8658"],[139,-23,13,6,"#91684c"],[148,-3,24,7,"#274658"],
			[110,-5,6,2.5,"#953c31"],[112,1,6,2.5,"#146658"],[110,7,6,2.5,"#f6c151"]]:
		var c := Vector2(site[0],site[1])
		var half := Vector2(site[2],site[3])*.5
		var corners := PackedVector2Array()
		for side in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			corners.append(transform*(c+side*half))
		canvas.draw_colored_polygon(corners,Color(site[4]))
	for tree in PLAN.data.trees:
		canvas.draw_circle(transform*Vector2(tree[0],tree[1]),1.2*scale_m,Color("#5e965e"))
