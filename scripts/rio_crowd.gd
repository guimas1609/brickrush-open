extends Node3D

# Elevated viewing terraces share the reusable crowd kit with Egypt.
# Each platform is level, supported down to the visible terrain, and clear
# of every road level, including the spiral's crossover.
var stands: Array[Node3D] = []

func setup(track: RacingTrack, night: bool) -> void:
	var stations: Array[float] = [45.0,310.0,track.distances[track.spiral_exit]+150.0,track.length_m-130.0]
	for station in stations:
		var index: int = track.index_at_distance(station)
		var outward: Vector3 = track.road_sides[index]
		outward.y = 0
		outward = outward.normalized()
		var placed := false
		for sign_value: float in [-1.0,1.0]:
			var direction := outward * sign_value
			var at: Vector3 = track.points[index] + direction * (track.road_width*.5+6.0)
			at.y = track.points[index].y+.08
			var pose := Transform3D(Basis.looking_at(-direction,Vector3.UP),at)
			if not _clear_of_road(track,pose): continue
			_build_terrace(track,pose,stands.size(),night)
			placed = true
			break
		if not placed: push_warning("No safe crowd terrace at distance %s" % station)
	preload("res://scripts/trackside_crowd_distribution.gd").populate(track, self, 195.0, [Color("178957"), Color("edc845"), Color("3078a0")])

func _clear_of_road(track: RacingTrack, pose: Transform3D) -> bool:
	for x: float in [-12.0,-6.0,0.0,6.0,12.0]:
		for z: float in [-1.5,2.5,7.0]:
			var point := pose * Vector3(x,0,z)
			for road_point: Vector3 in track.points:
				if Vector2(point.x-road_point.x,point.z-road_point.z).length() < track.road_width*.5+2.8:
					return false
	return true

func _build_terrace(track: RacingTrack, pose: Transform3D, number: int, night: bool) -> void:
	var terrace := Node3D.new()
	terrace.name = "RioTerrace_%d" % number
	terrace.transform = pose
	add_child(terrace)
	RacingGeometry.static_box(terrace,Vector3(24,.4,9),Vector3(0,-.2,3),Color("556572"))
	for x: float in [-10.0,10.0]:
		for z: float in [0.0,6.0]:
			var foot := terrace.to_global(Vector3(x,0,z))
			var terrain_y: float = track.art.scenery.rendered_height(foot.x,foot.z)
			var height := maxf(.5,foot.y-terrain_y)
			RacingGeometry.box(terrace,Vector3(.65,height,.65),Vector3(x,-height*.5,z),Color("344956"))
	var stand := preload("res://scenes/crowd_grandstand.tscn").instantiate()
	stand.name = "RioGrandstand_%d" % number
	stand.size_preset = "M"
	stand.crowd_seed = 6312+number*173
	stand.primary_color = Color("178957")
	stand.secondary_color = Color("edc845")
	stand.banner_text = ["RIO  /  TORCIDA","BRASIL  /  RACE CLUB","GUANABARA  /  FANS","RIO  /  LARGADA"][number%4]
	stand.collision_enabled = true
	terrace.add_child(stand)
	stands.append(stand)
	if night:
		for x: float in [-8.0,8.0]:
			var light := SpotLight3D.new()
			light.position = Vector3(x,7.0,-1.0)
			light.light_color = Color("ffe4b7")
			light.light_energy = 7.0
			light.spot_range = 22.0
			light.spot_angle = 65.0
			light.shadow_enabled = false
			terrace.add_child(light)
			light.look_at(terrace.to_global(Vector3(x*.4,1,3)))
			RacingGeometry.box(terrace,Vector3(.10,7,.10),Vector3(x,3.5,-1),Color("344956"))
			var housing := RacingGeometry.box(terrace,Vector3(.65,.20,.35),Vector3(x,7,-1),Color("fff0d0"))
			var material := housing.material_override as StandardMaterial3D
			material.emission_enabled = true
			material.emission = Color("ffe4b7")
			material.emission_energy_multiplier = 2.0
