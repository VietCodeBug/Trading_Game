extends RefCounted
## Visual trim only. Local +Z faces the street. Group by material per facade
## so a distant warehouse does not keep the foreground trim in the draw list.
var _parts := {}
var _unit := BoxMesh.new()

func _piece(finish: String, x: float, y: float, z: float, w: float, h: float, d: float, pitch := 0.0) -> void:
	if not _parts.has(finish):
		_parts[finish] = []
	var basis := Basis(Vector3.RIGHT, pitch).scaled_local(Vector3(w,h,d))
	_parts[finish].append(Transform3D(basis, Vector3(x,y,z)))

func _assemble(parent: Node3D, name: String, origin: Vector3, yaw := 0.0) -> void:
	var finishes := {
		"Steel": ["#304455", .46, .38], "Sill": ["#586365", .87, .0],
		"Bronze": ["#c78b48", .34, .52], "Glass": ["#527c89", .18, .16],
		"Timber": ["#ae6743", .76, .0], "Enamel": ["#195749", .41, .09],
		"Paver": ["#928674", .94, .0],
		"Render": ["#b99469", .88, .0]
	}
	var root := Node3D.new()
	root.name = name
	root.position = origin
	root.rotation.y = yaw
	parent.add_child(root)
	for key in _parts:
		var batch := MultiMesh.new()
		batch.mesh = _unit
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.instance_count = _parts[key].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, _parts[key][i])
		var node := MultiMeshInstance3D.new()
		node.name = key
		node.multimesh = batch
		var finish := StandardMaterial3D.new()
		finish.albedo_color = Color(finishes[key][0])
		finish.roughness = finishes[key][1]
		finish.metallic = finishes[key][2]
		node.material_override = finish
		root.add_child(node)
	_parts.clear()

# Override only this instance's imported surfaces, never the shared shop pack.
func _finish(holder: Node3D, changes: Dictionary) -> void:
	if not holder:
		return
	for mesh in holder.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i) as StandardMaterial3D
			if not mat or not changes.has(mat.resource_name):
				continue
			var values: Array = changes[mat.resource_name]
			var local := mat.duplicate() as StandardMaterial3D
			local.roughness = values[0]
			if values.size() > 1:
				local.albedo_color = Color(values[1])
			if values.size() > 2:
				local.albedo_texture = null
			mesh.set_surface_override_material(i,local)

func market(city: Node3D, shop: Node3D, pos: Vector3) -> void:
	_finish(shop, {"Mat_ShopTileCream": [.86,"#c7b99d",true],
		"Mat_GalvSteel": [.39], "Mat_DarkIron": [.48]})
	# Timber jambs and a continuous recessed kick plate below each display.
	for side in [-1,1]:
		var center: float = side*3.41
		# Long stone courses to meet the existing square pavement at the apron.
		for i in 4:
			_piece("Paver",side*(1.82+i*1.14),.004,4.89,1.129,.008,1.04)
		_piece("Sill",side*3.52,.006,5.47,4.57,.012,.096)
		_piece("Sill",center,.137,4.35,4.78,.274,.11)
		_piece("Bronze",center,.285,4.41,4.78,.032,.046)
		_piece("Enamel",center,.46,4.35,4.78,.31,.088)
		for x in [side*5.51,side*1.43]:
			_piece("Enamel",x,1.92,4.322,.34,2.61,.063)
			for j in [-1,0,1]:
				_piece("Timber",x+.102*j,1.92,4.38,.075,2.60,.074)
		_piece("Bronze",center,.655,4.405,3.63,.043,.13)
	# High-contrast safety bands on the two sliding glass leaves.
	for side in [-1, 1]:
		_piece("Enamel", side * .61, 1.39, 4.222, 1.10, .085, .008)
		_piece("Bronze", side * .61, 1.46, 4.222, 1.10, .016, .008)
	# Inlaid mineral entry apron, flush with the existing paving.
	_piece("Sill",0,.007,4.86,2.46,.014,1.13)
	for j in range(-3,4):
		_piece("Steel",0,.017,4.87+j*.115,2.16,.008,.062)
	_piece("Bronze",0,.017,5.38,2.4,.008,.048)
	_piece("Enamel",0,3.28,4.36,11.62,.16,.24)
	_assemble(city,"MinaFront",pos)

func warehouse(city: Node3D, shop: Node3D, pos: Vector3) -> void:
	_finish(shop, {"Mat_CorrugatedSteel": [.69,"#9aaeb2"], "Mat_GalvSteel": [.4],
		"Mat_ShutterSteel": [.68,"#c8cfc6",true], "Mat_DarkIron": [.51,"#506471"]})
	_piece("Sill",0,.37,.048,11.78,.74,.12)
	_piece("Steel",0,.8,.093,11.82,.125,.18)
	for x in [-5.78,-1.94,1.94,5.78]:
		_piece("Steel",x,3.08,.106,.175,6.16,.21)
		_piece("Bronze",x,1.02,.223,.18,.22,.035)
	for x in [-3.86,0,3.86]:
		# High daylight band and deep reveals above the working floor.
		_piece("Steel",x,4.76,.035,3.61,1.44,.07)
		for j in range(4):
			_piece("Glass",x+(j-1.5)*.838,4.76,.082,.782,1.16,.038)
		_piece("Steel",x,5.51,.19,3.71,.11,.42)
		_piece("Bronze",x,4.02,.146,3.69,.084,.29)
		_piece("Steel", x, 5.06, .115, 3.50, .042, .046)
	_piece("Steel",0,6.15,.11,12.1,.19,.47)
	# Shaded personnel entrance in the east bay. Keep the return path open.
	_piece("Steel",3.85,1.39,.082,2.55,2.78,.18)
	_piece("Timber",3.85,1.32,.185,2.12,2.64,.06)
	for x in [3.33,4.37]:
		_piece("Steel",x,1.85,.23,.89,.95,.04)
		_piece("Glass",x,1.85,.26,.76,.82,.025)
		_piece("Bronze",lerpf(x,3.85,.79),1.1,.254,.054,.39,.082)
	for x in [2.57,5.13]:
		_piece("Steel",x,1.48,.18,.18,2.96,.38)
	_piece("Steel",3.85,3.07,.50,3.53,.16,1.15,.11)
	_piece("Bronze",3.85,3.01,1.075,3.54,.118,.055)
	for x in [-3.86,0]:
		_piece("Steel",x,2.35,.045,2.34,1.14,.11)
		for i in 6:
			_piece("Sill",x,1.94+.16*i,.14,2.14,.082,.18,.38)
	# Meeting stile, scuff plates and rain hardware on the loading entrance.
	_piece("Steel", 3.85, 1.31, .222, .032, 2.62, .018)
	for x in [3.33, 4.37]:
		_piece("Sill", x, .24, .225, .96, .31, .018)
		_piece("Steel", x, 1.99, .28, .84, .035, .026)
		for y in [.56, .94]:
			_piece("Bronze", x, y, .222, .84, .035, .012)
	for x in [2.65, 5.05]:
		_piece("Steel", x, 2.76, .60, .072, .085, .95, -.48)
	_piece("Steel", 5.52, 3.03, .092, .108, 6.06, .16)
	for y in [.36, 1.66, 3.48, 5.74]:
		_piece("Bronze", 5.52, y, .106, .155, .079, .185)
	# Raised intake guards, clear of the pedestrian approach.
	for x in [-3.86, 0]:
		_piece("Steel", x, 2.98, .20, 2.53, .085, .46, .14)
		_piece("Bronze", x, 1.72, .164, 2.40, .052, .30)
		_piece("Steel", x, 2.35, .248, .07, 1.12, .052)
	_assemble(city,"BigAlService",pos+Vector3.BACK*4.3)

func port(city: Node3D) -> void:
	# Two pitched planes and a setback ridge ventilator on the distant shed.
	_piece("Render",0,2.82,4.61,12.64,5.26,.08)
	_piece("Sill",0,.75,4.68,12.72,1.3,.18)
	for side in [-1,1]:
		_piece("Steel",0,6.05,side*2.48,13.56,.24,5.25,side*.254)
	_piece("Render",0,5.74,0,12.56,.72,4.42)
	_piece("Glass",0,6.91,0,8.72,.73,1.53)
	_piece("Steel",0,7.34,0,9.04,.16,1.98)
	for x in [-4.1,0,4.1]:
		_piece("Steel",x,2.04,4.708,3.56,3.45,.14)
		_piece("Glass",x,4.51,4.68,3.53,.77,.12)
	_piece("Steel",0,3.9,5.22,12.91,.17,1.62,.1)
	_assemble(city,"PortShed",Vector3(67.9,0,10.7),-PI*.5)


# Recessed display across the back of the entrance bay. It is behind the fixed
# glass in the exterior shell, independently of the playable interior.
func entry_display(front: Node3D, offset: Vector3, span: float, timber: String) -> void:
	_piece(timber, 0, 1.4, 0, span, 2.8, .06)
	var count := ceili(span / .153)
	for i in count:
		_piece("Steel" if timber == "Steel" else "Sill",
				span * ((i + .5) / count - .5), 1.37, .034, .021, 2.71, .027)
	_piece("Bronze", 0, 1.785, .066, span * .894, 1.19, .069)
	_piece("Steel", 0, 1.785, .113, span * .868, 1.129, .043)
	_piece("Bronze", 0, 2.508, .185, span, .053, .397)
	_piece(timber, 0, .491, .236, span, .932, .427)
	_piece("Bronze", 0, .864, .46, span, .028, .028)
	_piece("Paver", 0, .973, .236, span + .054, .056, .544)
	_assemble(front, "WindowNiche", offset)


func exit_hardware(room: Node3D, depth: float) -> void:
	_piece("Steel", 0, 1.13, .056, .04, 2.26, .07)
	_piece("Steel", 0, .171, .062, 1.57, .342, .052)
	_piece("Bronze", 0, .357, .067, 1.57, .027, .051)
	for side in [-1, 1]:
		_piece("Enamel", side*.395, 1.468, .057, .738, .095, .037)
		_piece("Bronze", side*.395, 1.541, .057, .738, .018, .04)
		_piece("Bronze", side*.109, 1.084, .162, .035, .501, .032)
		for y in [.901, 1.265]:
			_piece("Steel", side*.109, y, .11, .03, .044, .123)
	_assemble(room, "ExitHardware", Vector3(0,0,depth), PI)
