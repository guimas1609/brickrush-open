extends SceneTree
func _initialize() -> void:
 var sheet:=Image.create(1600,500,false,Image.FORMAT_RGB8)
 var x:=0
 for file in ["stock-long-side.png","stock27-side.png"]:
  var img:=Image.load_from_file("res://docs/"+file); img.convert(Image.FORMAT_RGB8); img.resize(800,500,Image.INTERPOLATE_LANCZOS); sheet.blit_rect(img,Rect2i(0,0,800,500),Vector2i(x,0)); x+=800
 sheet.save_png("res://docs/stock-short-comparison.png")
 sheet=Image.create(1920,400,false,Image.FORMAT_RGB8); x=0
 for num in [27,46,88]:
  var img:=Image.load_from_file("res://docs/stock%d-front.png"%num); img.convert(Image.FORMAT_RGB8); img.resize(640,400,Image.INTERPOLATE_LANCZOS); sheet.blit_rect(img,Rect2i(0,0,640,400),Vector2i(x,0)); x+=640
 sheet.save_png("res://docs/stock-paints.png")
 quit()

