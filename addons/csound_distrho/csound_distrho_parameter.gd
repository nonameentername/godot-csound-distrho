@tool
extends Resource
class_name CsoundDistrhoParameter

enum Hint {
	HINT_NONE = 0x0,
	HINT_PARAMETER_IS_AUTOMATABLE = 0x01,
	HINT_PARAMETER_IS_BOOLEAN = 0x02,
	HINT_PARAMETER_IS_INTEGER = 0x04,
	HINT_PARAMETER_IS_LOGARITHMIC = 0x08,
	HINT_PARAMETER_IS_OUTPUT = 0x10,
	HINT_PARAMETER_IS_TRIGGER = 0x22, # 0x20 | HINT_PARAMETER_IS_BOOLEAN
	HINT_PARAMETER_IS_HIDDEN = 0x40,
}

enum Designation {
	PARAMETER_DESIGNATION_NONE = 0,
	PARAMETER_DESIGNATION_BYPASS = 1,
}

enum PortGroup {
	PORT_GROUP_NONE = -1,
	PORT_GROUP_MONO = -2,
	PORT_GROUP_STEREO = -3,
}

@export var name: String = ""
@export var short_name: String = ""
@export var symbol: String = ""
@export var unit: String = ""
@export var description: String = ""

@export_group("Range")
@export var default_value: float = 0.0
@export var min_value: float = 0.0
@export var max_value: float = 1.0

@export_group("Options")
@export_flags("Automatable:1", "Boolean:2", "Integer:4", "Logarithmic:8", "Output:16", "Trigger:32", "Hidden:64")
var hints: int = Hint.HINT_PARAMETER_IS_AUTOMATABLE
@export var designation: Designation = Designation.PARAMETER_DESIGNATION_NONE
@export_range(0, 127) var midi_cc: int = 0
@export var group_id: PortGroup = PortGroup.PORT_GROUP_NONE
@export var enumeration_values: Dictionary = {}


static func create(
	p_name: String,
	p_symbol: String,
	p_default_value: float = 0.0,
	p_min_value: float = 0.0,
	p_max_value: float = 1.0,
	p_hints: int = Hint.HINT_PARAMETER_IS_AUTOMATABLE,
	p_short_name: String = "",
	p_unit: String = "",
	p_description: String = "",
	p_midi_cc: int = 0,
	p_designation: Designation = Designation.PARAMETER_DESIGNATION_NONE,
	p_group_id: PortGroup = PortGroup.PORT_GROUP_NONE,
	p_enumeration_values: Dictionary = {}
) -> CsoundDistrhoParameter:
	var param := CsoundDistrhoParameter.new()
	param.name = p_name
	param.short_name = p_short_name if not p_short_name.is_empty() else p_symbol
	param.symbol = p_symbol
	param.unit = p_unit
	param.description = p_description
	param.default_value = p_default_value
	param.min_value = p_min_value
	param.max_value = p_max_value
	param.hints = p_hints
	param.midi_cc = p_midi_cc
	param.designation = p_designation
	param.group_id = p_group_id
	param.enumeration_values = p_enumeration_values
	return param


func to_dict() -> Dictionary:
	return {
		"default_value": default_value,
		"description": description,
		"designation": int(designation),
		"enumeration_values": enumeration_values,
		"group_id": int(group_id),
		"hints": hints,
		"max_value": max_value,
		"midi_cc": midi_cc,
		"min_value": min_value,
		"name": name,
		"short_name": short_name if not short_name.is_empty() else symbol,
		"symbol": symbol,
		"unit": unit,
	}
