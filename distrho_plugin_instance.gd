@tool
extends CsoundDistrhoPluginInstance


func get_plugin_name() -> String:
	return "GodotCsoundDistrho"


func get_uri() -> String:
	return "https://github.com/nonameentername/godot-csound-distrho"


func get_label() -> String:
	return "godot-csound-distrho"


func get_description() -> String:
	return "Godot Csound DISTRHO plugin"


func get_maker() -> String:
	return "godot-csound-distrho"


func get_homepage() -> String:
	return "https://github.com/nonameentername/godot-csound-distrho"


func get_license() -> String:
	return "MIT"


func get_version() -> String:
	return "0.1.0"


func get_unique_id() -> String:
	# unique_id should be 4 characters
	return "GCsD"


func get_csd() -> String:
	return "res://default.csd"


func get_parameters() -> Array[CsoundDistrhoParameter]:
	return [
		CsoundDistrhoParameter.create(
			"Volume",
			"V",
			0.5,
			0.0,
			1.0,
			CsoundDistrhoParameter.Hint.HINT_PARAMETER_IS_AUTOMATABLE,
			"vol",
			"dB",
			"Master output volume",
			7
		)
	]
