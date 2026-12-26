class_name MusicPicker
extends Node
## Lets the player choose the battle music.
##
## Desktop systems open a file dialog. A browser may not look at the player's files, so the web and phone
## version goes through the music of the game instead.

signal picked(stream: AudioStream)
signal cancelled

const PLAYLIST: PackedStringArray = [
	"res://Musics/mus_stop_syurga.ogg",
	"res://Musics/single_attack.ogg",
	"res://Musics/mus_credits.ogg",
	"res://Musics/mus_museum.ogg",
]

var _track: int = 0


func pick() -> void:
	if OS.has_feature("web") or OS.has_feature("mobile"):
		_track = (_track + 1) % PLAYLIST.size()
		picked.emit.call_deferred(load(PLAYLIST[_track]) as AudioStream)
		return
	var dialog: FileDialog = FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = ["*.ogg,*.mp3,*.wav"]
	dialog.size = Vector2i(700, 500)
	dialog.file_selected.connect(_on_file_selected)
	dialog.canceled.connect(cancelled.emit)
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered()


## Returns null if the file is not a playable song.
static func load_song(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"ogg":
			var ogg: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(path)
			if ogg != null:
				ogg.loop = true
			return ogg
		"mp3":
			var mp3: AudioStreamMP3 = AudioStreamMP3.load_from_file(path)
			if mp3 != null:
				mp3.loop = true
			return mp3
		"wav":
			var wav: AudioStreamWAV = AudioStreamWAV.load_from_file(path)
			if wav != null:
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
			return wav
	return null


func _on_file_selected(path: String) -> void:
	var song: AudioStream = load_song(path)
	if song != null:
		picked.emit(song)
	else:
		cancelled.emit()
