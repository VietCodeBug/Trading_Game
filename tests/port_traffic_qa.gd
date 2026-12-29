extends "res://tests/district_a_traffic_qa.gd"
## Run at 60Hz with four east/west vehicles and a pedestrian at the ferry crossing.
const Port := preload("res://game/city/district_c.gd")


func _run() -> void:
	var traffic := Traffic.new()
	root.add_child(traffic)
	traffic.setup(_placeholder_model,0.,.14)
	traffic.connect_port(Port.points(Port.PLAN.data.drive))
	var walker := Node3D.new()
	root.add_child(walker)
	var returned := {}
	var reached := {}
	var interruptions := 0
	var contacts := 0
	var yielded := false
	for i in range(14400):
		walker.position = Vector3(103,.18,-14.6) if i < 2400 else Vector3(80,.18,4)
		var last := {}
		for v in traffic._vehicles:
			if v.active:
				last[v] = v.body.position
		traffic.advance(STEP_SECONDS,walker,null,false)
		for v in traffic._vehicles:
			if v.lane > 1:
				continue
			if last.has(v) and last[v].x > 35. and (not v.active or v.body.position.distance_to(last[v])>.17):
				interruptions += 1
			if not v.active:
				continue
			var p := v.body.position
			if p.x>155.:
				reached[v] = true
			if reached.has(v) and v.lane==1 and p.x<35.:
				returned[v] = true
			if p.x>97. and p.x<102. and p.z>-16. and v.speed<.05 and i<2400:
				yielded = true
			if p.x<35.:
				continue
			if p.distance_to(walker.position)<1.5:
				contacts += 1
			for other in traffic._vehicles:
				if other!=v and other.active and p.distance_to(other.body.position)<5. and _overlap(v,other):
					contacts += 1
	print("PORT TRAFFIC QA | returned ",returned.size()," | jumps ",interruptions," | contacts ",contacts," | yielded ",yielded)
	quit(0 if returned.size()==4 and interruptions==0 and contacts==0 and yielded else 1)


func _overlap(a: Traffic.Vehicle,b: Traffic.Vehicle) -> bool:
	var offset := a.body.position - b.body.position
	var ax := a.body.basis.x
	var az := a.body.basis.z
	var bx := b.body.basis.x
	var bz := b.body.basis.z
	for axis: Vector3 in [ax,az,bx,bz]:
		var limit := absf(ax.dot(axis)) * (a.collider.shape as BoxShape3D).size.x*.5 + absf(az.dot(axis))*a.half_length
		limit += absf(bx.dot(axis)) * (b.collider.shape as BoxShape3D).size.x*.5 + absf(bz.dot(axis))*b.half_length
		if absf(offset.dot(axis))>limit:
			return false
	return true
