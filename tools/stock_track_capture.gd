extends SceneTree
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 root.size=Vector2i(1280,800)
 var selection=root.get_node("GameSelection")
 selection.selected_car=selection.index_for("stock27"); selection.selected_mode="arena"; selection.launched_from_menu=true
 var scene: Node=load("res://scenes/cristo_technic.tscn").instantiate(); root.add_child(scene)
 await create_timer(12).timeout
 var car=scene.get("car")
 if car:
  print("STOCK_CHECK mass=",car.mass," wheels=",car.wheel_rotors.size()," position=",car.global_position)
 if car:
  car.driver.automated=true; car.driver.throttle=.65
  await create_timer(3).timeout
  print("DRIVE_SPEED ",car.linear_velocity.length())
  car.driver.throttle=0; car.driver.brake=1
  await create_timer(2).timeout
  print("BRAKE_SPEED ",car.linear_velocity.length())
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://docs/stock-track.png")
 quit()
