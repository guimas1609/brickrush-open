extends RefCounted

static func attach(parent: Node, track: RacingTrack, canvas_layer: int = 0) -> void:
	# Only the official forward Rio circuit has validated ranked history.
	if not is_instance_valid(track) or track.get_script().resource_path != "res://scripts/cristo_track.gd" or track.reverse_enabled or not bool(ProjectSettings.get_setting("application/config/ranking_public_enabled", false)):
		return
	var base_url := str(ProjectSettings.get_setting("application/config/ranking_api_url", "")).strip_edges().trim_suffix("/")
	if base_url.is_empty(): return
	var layer := CanvasLayer.new(); layer.layer = canvas_layer; parent.add_child(layer)
	var label := Label.new(); label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); label.offset_top = 2; label.offset_bottom = 28
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 17); label.add_theme_color_override("font_color", Color("ffcf52")); label.add_theme_color_override("font_outline_color", Color("101d2b")); label.add_theme_constant_override("outline_size", 4); label.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(label)
	var request := HTTPRequest.new(); request.timeout = 8.0; parent.add_child(request)
	request.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		request.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200: layer.queue_free(); return
		var data: Variant = JSON.parse_string(body.get_string_from_utf8())
		if not data is Dictionary or str(data.get("track", "")) != "rio": layer.queue_free(); return
		var name := str(data.get("name", "")).strip_edges(); var millis := int(data.get("millis", 0))
		if name.is_empty() or millis < 1: layer.queue_free(); return
		label.text = "RECORDE DA PISTA  ·  %s  ·  %d:%06.3f" % [name, millis / 60000, (millis % 60000) / 1000.0]
	)
	if request.request(base_url + "/record?track=rio") != OK:
		request.queue_free(); layer.queue_free()
