@tool
extends RefCounted
class_name CsoundDistrhoPluginInstance

const PROJECT_SETTING_PATH := "audio/csound_distrho/plugin_instance"
const DEFAULT_INSTANCE_PATH := "res://distrho_plugin_instance.gd"


func get_plugin_name() -> String:
	return "CsoundDistrho"


func get_uri() -> String:
	return "https://github.com/nonameentername/csound-distrho"


func get_label() -> String:
	return "csound-distrho"


func get_description() -> String:
	return "Csound DISTRHO plugin"


func get_maker() -> String:
	return "csound-distrho"


func get_homepage() -> String:
	return "https://github.com/nonameentername/csound-distrho"


func get_license() -> String:
	return "MIT"


func get_version() -> String:
	return "0.1.0"


func get_unique_id() -> String:
	return "csnd"


func get_brand_id() -> String:
	return "CSnd"


func get_csd() -> String:
	return "res://default.csd"


func get_ui_width() -> int:
	return 640


func get_ui_height() -> int:
	return 240


func is_ui_resizable() -> bool:
	return true


func is_ui_debug() -> bool:
	return false


func get_ui_root() -> String:
	return "ui"


func get_ui_entry() -> String:
	return "index.html"


func get_parameters() -> Array[CsoundDistrhoParameter]:
	return []


func get_input_ports() -> Array[CsoundDistrhoAudioPort]:
	return [
		CsoundDistrhoAudioPort.create(
			"Input Left", "input_left", CsoundDistrhoAudioPort.PortGroup.PORT_GROUP_STEREO
		),
		CsoundDistrhoAudioPort.create(
			"Input Right", "input_right", CsoundDistrhoAudioPort.PortGroup.PORT_GROUP_STEREO
		),
	]


func get_output_ports() -> Array[CsoundDistrhoAudioPort]:
	return [
		CsoundDistrhoAudioPort.create(
			"Output Left", "output_left", CsoundDistrhoAudioPort.PortGroup.PORT_GROUP_STEREO
		),
		CsoundDistrhoAudioPort.create(
			"Output Right", "output_right", CsoundDistrhoAudioPort.PortGroup.PORT_GROUP_STEREO
		),
	]


func get_programs() -> Array[String]:
	return ["default"]


func get_state_values() -> Dictionary:
	return {}


func to_dict() -> Dictionary:
	var params_arr: Array = []
	for p in get_parameters():
		if p != null:
			params_arr.append(p.to_dict())

	var in_ports_arr: Array = []
	for port in get_input_ports():
		if port != null:
			in_ports_arr.append(port.to_dict())

	var out_ports_arr: Array = []
	for port in get_output_ports():
		if port != null:
			out_ports_arr.append(port.to_dict())

	return {
		"brand_id": get_brand_id(),
		"csd": get_csd().trim_prefix("res://"),
		"description": get_description(),
		"homepage": get_homepage(),
		"input_ports": in_ports_arr,
		"label": get_label(),
		"license": get_license(),
		"maker": get_maker(),
		"name": get_plugin_name(),
		"output_ports": out_ports_arr,
		"parameters": params_arr,
		"programs": get_programs(),
		"state_values": get_state_values(),
		"ui":
		{
			"debug": is_ui_debug(),
			"entry": get_ui_entry(),
			"height": get_ui_height(),
			"resizable": is_ui_resizable(),
			"root": get_ui_root(),
			"width": get_ui_width(),
		},
		"unique_id": get_unique_id(),
		"uri": get_uri(),
		"version": get_version(),
	}


func to_json_string() -> String:
	return JSON.stringify(to_dict(), "  ") + "\n"


static func load_project_plugin_info_json() -> PackedByteArray:
	var instance_path := str(
		ProjectSettings.get_setting(PROJECT_SETTING_PATH, DEFAULT_INSTANCE_PATH)
	)
	if not instance_path.is_empty() and ResourceLoader.exists(instance_path):
		var res := ResourceLoader.load(instance_path)
		if res is GDScript:
			var obj = res.new()
			if obj != null and obj.has_method("to_json_string"):
				var json_text: String = obj.call("to_json_string")
				return json_text.to_utf8_buffer()
		elif res != null and res.has_method("to_json_string"):
			var json_text: String = res.call("to_json_string")
			return json_text.to_utf8_buffer()

	if FileAccess.file_exists("res://distrho_plugin_info.json"):
		return FileAccess.get_file_as_bytes("res://distrho_plugin_info.json")

	return PackedByteArray()
