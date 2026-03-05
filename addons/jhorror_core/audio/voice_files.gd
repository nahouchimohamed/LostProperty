class_name JHVoiceFiles
extends RefCounted
## Finds the human voice recording for a dialogue line. A line's own voice_file wins; otherwise
## the game's voice folder (project setting "jhorror/voice/folder", e.g. "res://my_game/voice/")
## is searched for "<text_key>.wav" or ".ogg". A freshly recorded WAV that Godot has not imported
## yet is read straight from disk, so a new take plays the next time the line comes up.

const SETTING := "jhorror/voice/folder"


static func folder() -> String:
	return str(ProjectSettings.get_setting(SETTING, ""))


static func path_for(line: JHDialogueLine) -> String:
	if line == null:
		return ""
	if line.voice_file != "":
		return line.voice_file
	var dir := folder()
	if dir == "" or line.text_key == &"":
		return ""
	for ext: String in [".wav", ".ogg"]:
		var p := dir.path_join(String(line.text_key) + ext)
		if FileAccess.file_exists(p) or ResourceLoader.exists(p):
			return p
	return ""


static func has_voice(line: JHDialogueLine) -> bool:
	return path_for(line) != ""


static func load_for(line: JHDialogueLine) -> AudioStream:
	var p := path_for(line)
	if p == "":
		return null
	# the raw file first (only there in the editor/dev runs): picks up a take recorded a moment ago
	if p.ends_with(".wav") and FileAccess.file_exists(p):
		var s := AudioStreamWAV.load_from_file(p)
		if s != null:
			return s
	if ResourceLoader.exists(p):
		return load(p) as AudioStream
	return null
