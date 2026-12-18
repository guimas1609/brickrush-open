extends SceneTree
func _initialize() -> void: call_deferred("review")
func review() -> void:
	var lobby = load("res://scripts/online_lobby.gd").new(); root.add_child(lobby)
	lobby.address.text = "https://example.com"; lobby.nickname.text = "Piloto"
	lobby.code_entry.text = "0427"; assert(lobby._valid_input(true))
	lobby.code_entry.text = "427"; assert(not lobby._valid_input(true))
	lobby.code_entry.text = "ABCD"; assert(not lobby._valid_input(true))
	assert(lobby.code_entry.max_length == 4)
	print("FOUR DIGIT CODE REVIEW PASSED"); quit()
