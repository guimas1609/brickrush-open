class_name EgyptLayout
extends RefCounted

const ROAD_WIDTH := 13.0
const START_ANCHOR := 0
const OASIS_SITE := Vector2(56,-70)
const SPHINX_RADIUS := 27.5
const SPHINX_CLEARANCE := 5.5
static var _sphinx_site: Dictionary = {}

static func sphinx_site() -> Dictionary:
	if not _sphinx_site.is_empty(): return _sphinx_site
	var reference := Vector2(157,-112)
	var closest := Vector2.ZERO
	var distance := INF
	var road := centerline()
	for i in road.size():
		var a := Vector2(road[i].x,road[i].z)
		var b := Vector2(road[(i+1)%road.size()].x,road[(i+1)%road.size()].z)
		var point := Geometry2D.get_closest_point_to_segment(reference,a,b)
		if point.distance_squared_to(reference)<distance:
			distance=point.distance_squared_to(reference)
			closest=point
	var setback := SPHINX_RADIUS+ROAD_WIDTH*.5+SPHINX_CLEARANCE+1.0
	_sphinx_site={"at":closest+(reference-closest).normalized()*setback,"faces":closest}
	return _sphinx_site

# V2 é deliberadamente um anel externo: os monumentos ficam como marcos no
# interior do circuito, nunca como obstáculos no asfalto.
static func anchors() -> Array[Vector3]:
	return [
		Vector3(-230,0,-35), Vector3(-245,0,-85), Vector3(-235,0,-140),
		Vector3(-200,0,-205), Vector3(-130,0,-245), Vector3(-55,0,-260),
		Vector3(25,0,-250), Vector3(95,0,-225), Vector3(150,0,-190),
		Vector3(200,0,-145), Vector3(225,0,-85), Vector3(220,0,-40),
		Vector3(195,0,5), Vector3(175,0,45), Vector3(140,0,80),
		Vector3(105,0,95), Vector3(80,0,130), Vector3(45,0,170),
		Vector3(-10,0,190), Vector3(-70,0,230), Vector3(-120,0,260),
		Vector3(-190,0,260), Vector3(-245,0,215), Vector3(-270,0,135),
		Vector3(-265,0,90), Vector3(-235,0,55), Vector3(-205,0,30),
		Vector3(-220,0,-5)
	]

static func monuments() -> Array[Dictionary]:
	return [
		{"name":"PIRÂMIDE 1", "at":Vector2(-125,-138), "radius":60.0},
		{"name":"PIRÂMIDE 2", "at":Vector2(-18,66), "radius":70.0},
		{"name":"PIRÂMIDE 3", "at":Vector2(-157,183), "radius":52.0},
		{"name":"ESFINGE", "at":sphinx_site().at, "radius":SPHINX_RADIUS, "clearance_buffer":SPHINX_CLEARANCE}
	]

static func centerline() -> PackedVector3Array:
	var source:=anchors()
	var curve:=Curve3D.new()
	curve.bake_interval=3.0
	for i in range(source.size()+1):
		var index:=i%source.size()
		var tangent:=(source[(index+1)%source.size()]-source[posmod(index-1,source.size())])/5.0
		curve.add_point(source[index],-tangent,tangent)
	var result:=curve.get_baked_points()
	result.resize(result.size()-1)
	return result

static func validate(points: PackedVector3Array, width: float = ROAD_WIDTH) -> PackedStringArray:
	var errors:=PackedStringArray()
	if points.size()<4:
		errors.append("A pista precisa de ao menos quatro pontos.")
		return errors
	for i in points.size():
		var a:=Vector2(points[i].x,points[i].z)
		var b:=Vector2(points[(i+1)%points.size()].x,points[(i+1)%points.size()].z)
		if a.distance_to(b)<.5:
			errors.append("Segmento degenerado no índice %d." % i)
		for j in range(i+2,points.size()):
			if i==0 and j==points.size()-1:
				continue
			var c:=Vector2(points[j].x,points[j].z)
			var d:=Vector2(points[(j+1)%points.size()].x,points[(j+1)%points.size()].z)
			if Geometry2D.segment_intersects_segment(a,b,c,d) != null:
				errors.append("Cruzamento entre os segmentos %d e %d." % [i,j])
	for monument in monuments():
		var clearance:=float(monument.radius)+width*.5+float(monument.get("clearance_buffer",8.0))
		for i in points.size():
			var a:=Vector2(points[i].x,points[i].z)
			var b:=Vector2(points[(i+1)%points.size()].x,points[(i+1)%points.size()].z)
			if Geometry2D.get_closest_point_to_segment(monument.at,a,b).distance_to(monument.at)<clearance:
				errors.append("Faixa muito próxima de %s." % monument.name)
				break
	return errors
