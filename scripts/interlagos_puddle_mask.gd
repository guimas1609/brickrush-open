extends RefCounted

const SIZE := 256
var image: Image
var texture: ImageTexture
var bounds := Rect2()

func build(track: RacingTrack) -> void:
	if track.points.is_empty(): return
	var low:=Vector2(INF,INF)
	var high:=Vector2(-INF,-INF)
	for point: Vector3 in track.points:
		low=low.min(Vector2(point.x,point.z))
		high=high.max(Vector2(point.x,point.z))
	low-=Vector2(44,44); high+=Vector2(44,44)
	bounds=Rect2(low,high-low)
	image=Image.create(SIZE,SIZE,false,Image.FORMAT_RF)
	for y in SIZE:
		for x in SIZE:
			var uv:=Vector2((float(x)+.5)/SIZE,(float(y)+.5)/SIZE)
			var point:=bounds.position+uv*bounds.size
			var flow:=point+Vector2(_noise(point*.09),_noise(point*.13+Vector2(7.3,7.3)))*1.8
			var pooling:=_noise(flow*.14)*.65+_noise(flow*.43)*.35
			image.set_pixel(x,y,Color(pooling,0,0,1))
	texture=ImageTexture.create_from_image(image)

func _hash(point: Vector2) -> float:
	var cell:=Vector2(floorf(point.x),floorf(point.y))
	var value:=sin(cell.dot(Vector2(127.1,311.7)))*43758.5453
	return value-floorf(value)

func _noise(point: Vector2) -> float:
	var cell:=Vector2(floorf(point.x),floorf(point.y))
	var blend:=Vector2(point.x-cell.x,point.y-cell.y)
	blend=blend*blend*(Vector2(3,3)-2.0*blend)
	var a:=lerpf(_hash(cell),_hash(cell+Vector2(1,0)),blend.x)
	var b:=lerpf(_hash(cell+Vector2(0,1)),_hash(cell+Vector2(1,1)),blend.x)
	return lerpf(a,b,blend.y)
