extends Node3D
## Western extension of the old boardwalk. The old stalls, tower, pilot boat,
## casino and their saved positions stay in place.
const Layout := preload("res://game/city/quay_layout.gd")
const KIT := "res://game/assets/harbor/south_quay.glb"
var city: DistrictAWorld
var bay: Node3D


func build(parent: Node3D) -> void:
	name = "SouthQuay"
	bay = parent
	city = bay.city
	bay.add_child(self)
	_surface()
	_edge()
	_exchange()
	_garden()
	_marina()
	for key in Layout.STOPS:
		var stop: Array = Layout.STOPS[key]
		bay._pin(key,stop[0],_at(stop[1],.14),bay.MINT)


func _at(p: Vector2, height := 0.) -> Vector3:
	return Vector3(p.x,height,p.y)


func _model(key: String, p: Vector2, yaw := 0.) -> Node3D:
	var mesh := city._quay_model(key,self,_at(p),KIT)
	mesh.rotation_degrees.y = yaw
	return mesh


func _surface() -> void:
	var polygon := PackedVector2Array(Layout.COAST)
	polygon.append(Vector2(18,30))
	var triangles := Geometry2D.triangulate_polygon(polygon)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,triangles.size(),3):
		for k in [0,1,2]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(_at(polygon[triangles[i+k]],.14))
	var deck := MeshInstance3D.new()
	deck.mesh = surface.commit()
	var paving := ShaderMaterial.new()
	paving.shader = preload("res://game/assets/harbor/south_walk.gdshader")
	deck.material_override = paving
	deck.name = "Waterfront"
	add_child(deck)
	deck.create_trimesh_collision()


func _batch(label: String, transforms: Array[Transform3D], material: Material) -> void:
	var pieces := MultiMesh.new()
	pieces.transform_format = MultiMesh.TRANSFORM_3D
	pieces.mesh = BoxMesh.new()
	pieces.instance_count = transforms.size()
	for i in transforms.size():
		pieces.set_instance_transform(i,transforms[i])
	var holder := MultiMeshInstance3D.new()
	holder.name = label
	holder.multimesh = pieces
	holder.material_override = material
	add_child(holder)


func _edge() -> void:
	# A collision chord behind every run of balusters. Three draws for the
	# entire waterfront, including the marker caps linked to the day cycle.
	var iron: Array[Transform3D] = []
	var wood: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	for i in range(1,Layout.COAST.size()):
		var a: Vector2 = Layout.COAST[i-1]
		var b: Vector2 = Layout.COAST[i]
		var mid := (a+b)*.5
		var angle := -(b-a).angle()
		var length := a.distance_to(b)
		var basis := Basis(Vector3.UP,angle)
		var guard := city._add_collider_box(self,"ShoreGuard",_at(mid,2),Vector3(length+.11,4,.19))
		guard.rotation.y = angle
		for y in [.48,.91]:
			iron.append(Transform3D(basis.scaled_local(Vector3(length+.03,.044,.04)),_at(mid,y)))
		wood.append(Transform3D(basis.scaled_local(Vector3(length+.053,.079,.117)),_at(mid,1.16)))
		wood.append(Transform3D(basis.scaled_local(Vector3(length+.06,.4,.24)),_at(mid,.02)))
		var count := ceili(length/1.97)
		for k in count:
			var p := a.lerp(b,float(k)/count)
			iron.append(Transform3D(basis.scaled_local(Vector3(.123,1.25,.123)),_at(p,.611)))
			caps.append(Transform3D(basis.scaled_local(Vector3(.157,.07,.157)),_at(p,1.24)))
	_batch("Balusters",iron,bay._material(bay.INK))
	_batch("Handrails",wood,bay._material(Color("#945232")))
	_batch("CapLights",caps,bay.quay_caps)


func _exchange() -> void:
	_model("Exchange", Vector2.ZERO)
	city._add_collider_box(self,"ExchangeWalls",Vector3(0,2,34.9),Vector3(14.7,4,9.8))
	city.minimap_buildings.append({"pos":Vector2(0,35),"size":Vector2(14.7,10),"label":"","color":Color("#187c78")})
	for x in [-17.75,-13.54,-9.33,9.54]:
		var z := 38.8 if x < -11 else 38.36
		_model("Arcade",Vector2(x,z))
		city._terrace("RepairFlats" if x in [-13.54,9.54] else "BinderyFlat",self,Vector3(x,0,z),0)
		city._add_collider_box(self,"ArcadeWalls",Vector3(x,2,z-2.03),Vector3(4.21,4,4.37))
		city.minimap_buildings.append({"pos":Vector2(x,z-2.03),"size":Vector2(4.15,4.3),"label":"","color":Color("#be7960")})
	# Close the exposed backs of the existing two stalls. The narrow
	# service passage between the arcade and the bindery stays open.
	city._add_collider_box(self,"BinderyBack",Vector3(15.64,2,35.52),Vector3(4.62,4,8.52))
	city.minimap_buildings.append({"pos":Vector2(15.64,35.52),"size":Vector2(4.62,8.52),"label":"","color":Color("#c78260")})
	for x in [-4.45,0,4.45]:
		city._street_lights.append(city._add_omni_light(self,"CounterGlow",Vector3(x,2.5,40.29),Color("#ffce8c"),1.14,4.2))
	# Mark the pedestrian side of the service road and frame the second gate.
	for x in [-34,-30,-20,-16,-12,-8,8,12,16]:
		_model("Border",Vector2(x,30.47))
	for x in [-28,-22]:
		city._add_collider_box(self,"WestGatePillar",Vector3(x,1.94,30),Vector3(.28,3.6,.28))
	var gate := city._quay_model("Portico",self,Vector3(-53.85,0,1),"res://game/assets/harbor/market_walk.glb")
	gate.scale.x = 6./5.2


func _garden() -> void:
	for i in Layout.PALMS.size():
		var p: Vector2 = Layout.PALMS[i]
		var tree := _model("FlowerPalm",p,i*137.5)
		tree.scale.y = .85+.09*(i%5)
		city._add_collider_cylinder(self,"PalmBed",_at(p,.41),.81,.59)
	for entry in [Vector3(-40,38,1.13),Vector3(-41,43,.91),Vector3(-32,32,1.04),
			Vector3(-16,32,.81),Vector3(12,32,.86),Vector3(-28,49,.78)]:
		var pos := Vector3(entry.x,.14,entry.y)
		var crown := city._quay_model("FlameTree",self,pos,DistrictAWorld.CLOCK_GARDENS)
		crown.rotation.y = entry.x
		crown.scale = Vector3.ONE*entry.z
		city._cyl(self,"TreeRing",pos+Vector3.UP*.145,.85,.29,bay._material(Color("#35655a")),true)
	_model("Font",Layout.FONT)
	_cascades()
	city._add_collider_cylinder(self,"FountainRim",_at(Layout.FONT,.52),2.65,.81)
	for pool in [Vector2(2.33,.676),Vector2(.92,1.611),Vector2(.604,2.72)]:
		city._cyl(self,"Pool",_at(Layout.FONT,pool.y),pool.x,.018,bay.sea)
	for b in [Vector3(-39.5,40,90),Vector3(-35,34.3,0),Vector3(-36.8,43.52,157),
			Vector3(-16.7,40.18,-9),Vector3(-7.6,41.8,-12),Vector3(7.65,41.1,-8),Vector3(-37,65,0)]:
		_model("SlattedBench",Vector2(b.x,b.y),b.z)
		city._add_collider_box(self,"Bench",Vector3(b.x,.595,b.y),Vector3(2.08,.91,.58)).rotation_degrees.y = b.z
	for p in [Vector2(-31.7,43.4),Vector2(-22.7,37),Vector2(-37,35),Vector2(-37.6,51),
			Vector2(-32,65),Vector2(-21,46),Vector2(-10,48),Vector2(7.8,50),Vector2(11.35,40.4)]:
		var post := city._quay_model("GardenLamp",self,_at(p,.14),DistrictAWorld.CLOCK_GARDENS)
		city._add_collider_cylinder(self,"LampFoot",_at(p,1.12),.116,2)
		city._cyl(post,"Glass",Vector3.UP*1.89,.144,.41,bay.quay_caps)
		city._street_lights.append(city._add_omni_light(post,"WalkLight",Vector3.UP*1.89,Color("#ffe4ae"),1.,8.7))


func _marina() -> void:
	_model("Bandstand",Layout.STAND)
	for i in 8:
		var foot: Vector2 = Layout.STAND + Vector2.from_angle((i+.5)*TAU/8.)*3.43
		city._add_collider_cylinder(self,"BandstandPost",_at(foot,1.8),.2,3.58)
	city._street_lights.append(city._add_omni_light(self,"PavilionLight",_at(Layout.STAND,2.65),Color("#ffd894"),1.75,9))
	for mooring in [Vector3(-29,57,77),Vector3(-14,56,-24),Vector3(-41,60,112)]:
		var boat := _model("Sloop",Vector2(mooring.x,mooring.y),mooring.z)
		boat.position.y = .164
		boat.scale = Vector3.ONE*(.77 if mooring.x < -35 else 1.)
	var tender := city._quay_model("PilotBoat",self,Vector3(-22,.255,51.25))
	tender.rotation.y = .067
	tender.scale = Vector3.ONE*.85


func _cascades() -> void:
	# Each lip carries an independent set of parabolic water streams.
	# Batch the highlights and arc geometry in a single mesh.
	var jets := SurfaceTool.new()
	jets.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier in [Vector4(2.74,.78,1.58,.23),Vector4(1.63,1.18,.65,.65)]:
		for index in 12:
			var direction := Vector2.from_angle(index*TAU/12.+tier.x)
			var side := direction.orthogonal()*.038
			var prev := _at(Layout.FONT+direction*tier.y,tier.x)
			for j in range(1,11):
				var t := j*.1
				var next := _at(Layout.FONT+direction*(tier.y+t*tier.w),lerpf(tier.x,tier.z,t*t)+.08*t*(1.-t))
				var half_width := _at(side)*(1.-t*.36)
				for p in [prev-half_width,prev+half_width,next+half_width,prev-half_width,next+half_width,next-half_width]:
					jets.add_vertex(p)
				prev = next
	jets.generate_normals()
	var streams := MeshInstance3D.new()
	streams.mesh = jets.commit()
	var water := city._mat(Color("#bceee7"),.15,.12)
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	streams.material_override = water
	streams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(streams)
	city._street_lights.append(city._add_omni_light(self,"FountainGlow",_at(Layout.FONT,1.72),Color("#7ce3ee"),1.,6.3))
