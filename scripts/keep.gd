extends RefCounted
## Putting things on the disk so they can't be lost: the new one's written out in full under another name first, then the old
## one's stood aside, and only then does the new one take its place. Whenever the lights go out, there's a whole one there.

static var rescued := false            # the last one was in bits, and this is the one before it


static func put(path: String, text: String) -> bool:
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.flush()
	var good := f.get_error() == OK
	f.close()
	if not good or FileAccess.get_file_as_string(path + ".new").length() != text.length():
		return false
	var at := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(at, at + ".before")
	return DirAccess.rename_absolute(at + ".new", at) == OK


static func take(path: String) -> Dictionary:
	## What's there, or the next best thing. Empty if there's never been anything.
	rescued = false
	var there := FileAccess.file_exists(path)
	if there:
		var d := _read(path)
		if not d.is_empty():
			return d
	elif not FileAccess.file_exists(path + ".new"):
		return {}
	for end in [".new", ".before"]:
		var d := _read(path + end)
		if not d.is_empty():
			rescued = there
			if there:
				var at := ProjectSettings.globalize_path(path)
				DirAccess.rename_absolute(at, at + ".broken")
			return d
	return {}


static func any(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".new")


static func start_again(path: String) -> void:
	## A new one's begun. The old one goes in a drawer, not in the bin.
	var at := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(at, at.get_basename() + "_last_voyage.json")
	for end in [".new", ".before"]:
		if FileAccess.file_exists(path + end):
			DirAccess.remove_absolute(at + end)


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return {}
	return j.data
