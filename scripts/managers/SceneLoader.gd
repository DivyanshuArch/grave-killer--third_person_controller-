extends Node

const LOADING_SCREEN_SCENE_PATH: String = "res://scenes/ui/LoadingScreen.tscn"
const MIN_LOAD_TIME: float = 0.45

var _canvas_layer: CanvasLayer = null
var _loading_ui: LoadingScreen = null
var _target_path: String = ""
var _map_data: MapData = null
var _is_loading: bool = false
var _loading_timer: float = 0.0
var _fade_tween: Tween = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_canvas_layer()


func _setup_canvas_layer() -> void:
	_canvas_layer = CanvasLayer.new()
	_canvas_layer.layer = 100
	add_child(_canvas_layer)

	var scene_res = load(LOADING_SCREEN_SCENE_PATH) as PackedScene
	if scene_res:
		_loading_ui = scene_res.instantiate() as LoadingScreen
		_canvas_layer.add_child(_loading_ui)
		_loading_ui.visible = false
		_loading_ui.modulate.a = 0.0


func load_scene(path: String, map_data: MapData = null) -> void:
	if _is_loading or path.is_empty():
		return

	_target_path = path
	_map_data = map_data
	_is_loading = true
	_loading_timer = 0.0

	# Unpause tree so process runs during transition
	get_tree().paused = false

	if not _loading_ui:
		_setup_canvas_layer()

	if _loading_ui:
		_loading_ui.set_target_info(_target_path, _map_data)
		_loading_ui.update_progress(0.0)
		_loading_ui.visible = true

		if _fade_tween and _fade_tween.is_running():
			_fade_tween.kill()
		_fade_tween = create_tween()
		_fade_tween.tween_property(_loading_ui, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	ResourceLoader.load_threaded_request(_target_path)


func reload_current_scene() -> void:
	var curr_scene = get_tree().current_scene
	if curr_scene and not curr_scene.scene_file_path.is_empty():
		load_scene(curr_scene.scene_file_path)


func _process(delta: float) -> void:
	if not _is_loading:
		return

	_loading_timer += delta

	var progress_arr: Array = []
	var status = ResourceLoader.load_threaded_get_status(_target_path, progress_arr)
	var progress_val: float = progress_arr[0] if progress_arr.size() > 0 else 0.0

	if _loading_ui:
		_loading_ui.update_progress(progress_val)

	if status == ResourceLoader.THREAD_LOAD_LOADED and _loading_timer >= MIN_LOAD_TIME:
		_complete_scene_change()
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		push_error("SceneLoader failed to load: " + _target_path)
		_is_loading = false
		if _loading_ui:
			_loading_ui.visible = false


func _complete_scene_change() -> void:
	var packed_scene = ResourceLoader.load_threaded_get(_target_path) as PackedScene
	if packed_scene:
		get_tree().change_scene_to_packed(packed_scene)

	if _loading_ui:
		if _fade_tween and _fade_tween.is_running():
			_fade_tween.kill()
		_fade_tween = create_tween()
		_fade_tween.tween_property(_loading_ui, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_fade_tween.tween_callback(func():
			_loading_ui.visible = false
			_is_loading = false
		)
	else:
		_is_loading = false
