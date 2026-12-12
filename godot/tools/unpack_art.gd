extends SceneTree
# 사용법: godot --headless --path godot --script res://tools/unpack_art.gd -- <files.b64 경로>
func _init():
	var args := OS.get_cmdline_user_args()
	var b64 := FileAccess.get_file_as_string(args[0]).strip_edges()
	var files: Dictionary = JSON.parse_string(Marshalls.base64_to_utf8(b64))
	for k in files:
		var f := FileAccess.open("res://assets/" + k, FileAccess.WRITE)
		f.store_string(files[k])
		f.close()
	print("wrote ", files.size(), " files")
	quit()
