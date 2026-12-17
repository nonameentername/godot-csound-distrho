extends Node
class_name CsoundDistrhoBridge

signal plugin_info_loaded(info: Dictionary)
signal parameters_loaded(values: Array)
signal parameter_changed(index: int, symbol: String, value: float)
signal state_changed(key: String, value: String)
signal program_loaded(index: int)
signal midi_notes_changed(notes: PackedInt32Array)

var _api: JavaScriptObject = null
var _callbacks: Array = []


func is_available() -> bool:
	return _api != null


func _ready() -> void:
	if not OS.has_feature("web"):
		return

	_api = JavaScriptBridge.get_interface("csoundDistrho")
	if _api == null:
		push_warning("CsoundDistrhoBridge: window.csoundDistrho not found")
		return

	var on_param := JavaScriptBridge.create_callback(_js_on_parameter_changed)
	var on_state := JavaScriptBridge.create_callback(_js_on_state_changed)
	var on_program := JavaScriptBridge.create_callback(_js_on_program_loaded)
	var on_midi := JavaScriptBridge.create_callback(_js_on_midi_notes_changed)
	_callbacks.append_array([on_param, on_state, on_program, on_midi])

	_api.onParameterChanged(on_param)
	_api.onStateChanged(on_state)
	_api.onProgramLoaded(on_program)
	_api.onMidiNotesChanged(on_midi)

	_fetch_initial_data()


func _fetch_initial_data() -> void:
	var json := JavaScriptBridge.get_interface("JSON")

	var info_promise = _api.getPluginInfo()
	if info_promise != null:
		var wrap_info := JavaScriptBridge.create_callback(func(args):
			if args.size() > 0 and args[0] != null:
				var parsed = JSON.parse_string(str(json.stringify(args[0])))
				if typeof(parsed) == TYPE_DICTIONARY:
					plugin_info_loaded.emit(parsed)
		)
		_callbacks.append(wrap_info)
		info_promise.then(wrap_info)

	var params_promise = _api.getParameters()
	if params_promise != null:
		var wrap_params := JavaScriptBridge.create_callback(func(args):
			if args.size() > 0 and args[0] != null:
				var parsed = JSON.parse_string(str(json.stringify(args[0])))
				if typeof(parsed) == TYPE_ARRAY:
					parameters_loaded.emit(parsed)
		)
		_callbacks.append(wrap_params)
		params_promise.then(wrap_params)

	var notes_promise = _api.getActiveNotes()
	if notes_promise != null:
		var on_notes := JavaScriptBridge.create_callback(_js_on_midi_notes_changed)
		_callbacks.append(on_notes)
		notes_promise.then(on_notes)


func _js_on_parameter_changed(args: Array) -> void:
	if args.size() < 1 or args[0] == null:
		return
	var detail = args[0]
	parameter_changed.emit(int(detail.index), str(detail.symbol), float(detail.value))


func _js_on_state_changed(args: Array) -> void:
	if args.size() < 1 or args[0] == null:
		return
	var detail = args[0]
	state_changed.emit(str(detail.key), str(detail.value))


func _js_on_program_loaded(args: Array) -> void:
	if args.size() < 1 or args[0] == null:
		return
	program_loaded.emit(int(args[0].index))


func _js_on_midi_notes_changed(args: Array) -> void:
	var result := PackedInt32Array()
	if args.size() > 0 and args[0] != null:
		var json := JavaScriptBridge.get_interface("JSON")
		var parsed = JSON.parse_string(str(json.stringify(args[0])))
		if typeof(parsed) == TYPE_ARRAY:
			for n in parsed:
				result.append(int(n))
	midi_notes_changed.emit(result)


func set_parameter(index_or_symbol, value: float) -> void:
	if _api != null:
		_api.setParameter(index_or_symbol, value)


func begin_edit(index_or_symbol) -> void:
	if _api != null:
		_api.beginEdit(index_or_symbol)


func end_edit(index_or_symbol) -> void:
	if _api != null:
		_api.endEdit(index_or_symbol)


func send_note(channel: int, note: int, velocity: int) -> void:
	if _api != null:
		_api.sendNote(channel, note, velocity)


func set_state(key: String, value: String) -> void:
	if _api != null:
		_api.setState(key, value)


func resize(width: int, height: int) -> void:
	if _api != null:
		_api.resize(width, height)
