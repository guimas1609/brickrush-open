extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/weather/"))
	for name: String in ["sun","cloudy"]:
		var source := Image.load_from_file("res://assets/textures/weather/"+name+"_sky.hdr")
		print("SKY_IMAGE ",name," format=",source.get_format()," size=",source.get_size()," sample=",source.get_pixel(2048,512))
		source.convert(Image.FORMAT_RGBF)
		source.resize(512,256,Image.INTERPOLATE_LANCZOS)
		var preview := Image.create(512,256,false,Image.FORMAT_RGB8)
		var peak := 0.0
		var location := Vector2i.ZERO
		for y: int in range(256):
			for x: int in range(512):
				var color := source.get_pixel(x,y)
				var light := color.r*.2126+color.g*.7152+color.b*.0722
				if y<128 and light>peak:
					peak = light
					location = Vector2i(x,y)
				preview.set_pixel(x,y,Color(pow(color.r/(1+color.r),.4545),pow(color.g/(1+color.g),.4545),pow(color.b/(1+color.b),.4545)))
		preview.save_png("res://build/weather/"+name+"_sky_preview.png")
		print("SKY ",name," peak=",peak," uv=",Vector2(location)/Vector2(512,256))
	quit()
