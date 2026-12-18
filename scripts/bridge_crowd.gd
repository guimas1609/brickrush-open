extends "res://scripts/crowd_kit.gd"

# One row of cheering people; the bridge supplies its own stone parapets.
func _build_standing() -> void:
	row_count=1
	var columns := int(kit_width/.72)
	for i in columns:
		if _rng.randf()>occupancy: continue
		var x := lerpf(-kit_width*.5+.35,kit_width*.5-.35,float(i)/(columns-1))
		_person(Vector3(x,0,_rng.randf_range(-.10,.10)),false)
	for x: float in [-kit_width*.42,kit_width*.42]:
		_flag(Vector3(x,0,.10),2.5,.80,primary_color if x<0 else secondary_color)
