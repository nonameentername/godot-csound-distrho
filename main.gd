extends Control

@onready var bridge: CsoundDistrhoBridge = $Bridge
@onready var title_label: Label = $Margin/VBox/Title
@onready var volume_slider: HSlider = $Margin/VBox/VolumeRow/Slider
@onready var volume_value: Label = $Margin/VBox/VolumeRow/Value

var _updating_from_host := false


func _ready() -> void:
	bridge.plugin_info_loaded.connect(_on_plugin_info_loaded)
	bridge.parameters_loaded.connect(_on_parameters_loaded)
	bridge.parameter_changed.connect(_on_parameter_changed)

	volume_slider.drag_started.connect(func(): bridge.begin_edit(0))
	volume_slider.drag_ended.connect(func(_changed): bridge.end_edit(0))
	volume_slider.value_changed.connect(_on_volume_changed)


func _on_plugin_info_loaded(info: Dictionary) -> void:
	if info.has("name"):
		title_label.text = str(info["name"])


func _on_parameters_loaded(values: Array) -> void:
	if values.size() > 0:
		_set_volume_ui(float(values[0]))


func _on_parameter_changed(index: int, _symbol: String, value: float) -> void:
	if index == 0:
		_set_volume_ui(value)


func _set_volume_ui(value: float) -> void:
	_updating_from_host = true
	volume_slider.value = value
	volume_value.text = "%.2f" % value
	_updating_from_host = false


func _on_volume_changed(value: float) -> void:
	volume_value.text = "%.2f" % value
	if not _updating_from_host:
		bridge.set_parameter(0, value)
