extends AudioStreamPlayer

@export var playlist: Array[AudioStream] = []
@export var loop_playlist: bool = true
@export var auto_play: bool = true

var current_track_index: int = 0

func _ready() -> void:
	finished.connect(_on_finished)
	
	if auto_play and not playlist.is_empty():
		play_track(0)

func play_track(index: int) -> void:
	if playlist.is_empty():
		return
	
	if index < 0 or index >= playlist.size():
		return
	
	current_track_index = index
	stream = playlist[current_track_index]
	play()

func next_track() -> void:
	if playlist.is_empty():
		return
	
	var next_index: int = current_track_index + 1
	
	if next_index >= playlist.size():
		if loop_playlist:
			next_index = 0
		else:
			stop()
			return
			
	play_track(next_index)

func previous_track() -> void:
	if playlist.is_empty():
		return
	
	var prev_index: int = current_track_index - 1
	
	if prev_index < 0:
		if loop_playlist:
			prev_index = playlist.size() - 1
		else:
			prev_index = 0
			
	play_track(prev_index)

func _on_finished() -> void:
	next_track()
