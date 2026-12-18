class_name ShadowStartupWarmup
extends Node

var sun: DirectionalLight3D
var cover: ColorRect

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Directional cascades are allocated after the Rio scene, cars and cameras
	# join the World3D. Do not reveal their incomplete first update.
	if is_instance_valid(sun):
		sun.shadow_enabled = false
	var canvas := CanvasLayer.new()
	canvas.layer = 120
	add_child(canvas)
	cover = ColorRect.new()
	cover.color = Color(0.008,0.013,0.018,1.0)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(cover)
	call_deferred("_warm_and_reveal")

func _warm_and_reveal() -> void:
	# Two completed draws establish the scenario/camera transforms before the
	# cascade is enabled. A third completes the shadow-map draw itself.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if is_instance_valid(sun):
		sun.shadow_enabled = true
	await RenderingServer.frame_post_draw
	var reveal := create_tween()
	reveal.tween_property(cover,"color:a",0.0,0.16)
	await reveal.finished
	queue_free()
