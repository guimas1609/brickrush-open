extends SceneTree

const Layout=preload("res://scripts/egypt_layout.gd")

func _initialize() -> void:
	var points:=Layout.centerline()
	var nearest:=INF
	var nearest_a:=0
	var nearest_b:=0
	for i in points.size():
		var a:=Vector2(points[i].x,points[i].z)
		var b:=Vector2(points[(i+1)%points.size()].x,points[(i+1)%points.size()].z)
		for j in range(i+1,points.size()):
			var separation:=mini(abs(i-j),points.size()-abs(i-j))
			if separation<35:
				continue
			var c:=Vector2(points[j].x,points[j].z)
			var d:=Vector2(points[(j+1)%points.size()].x,points[(j+1)%points.size()].z)
			var distance:=minf(
				a.distance_to(Geometry2D.get_closest_point_to_segment(a,c,d)),
				c.distance_to(Geometry2D.get_closest_point_to_segment(c,a,b))
			)
			if distance<nearest:
				nearest=distance
				nearest_a=i
				nearest_b=j
	print("EGYPT_ROAD_CLEARANCE nearest=",nearest," segments=",nearest_a,"/",nearest_b," width=",Layout.ROAD_WIDTH)
	for monument in Layout.monuments():
		var monument_clearance:=INF
		for point in points:
			monument_clearance=minf(monument_clearance,Vector2(point.x,point.z).distance_to(monument.at))
		print("EGYPT_MONUMENT_CLEARANCE ",monument.name,"=",monument_clearance)
	quit()
