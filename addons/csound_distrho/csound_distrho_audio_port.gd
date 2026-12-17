@tool
extends Resource
class_name CsoundDistrhoAudioPort

enum Hint {
	HINT_NONE = 0x0,
	HINT_AUDIO_PORT_IS_CV = 0x1,
	HINT_AUDIO_PORT_IS_SIDECHAIN = 0x2,
	HINT_CV_PORT_HAS_BIPOLAR_RANGE = 0x10,
	HINT_CV_PORT_HAS_NEGATIVE_UNIPOLAR_RANGE = 0x20,
	HINT_CV_PORT_HAS_POSITIVE_UNIPOLAR_RANGE = 0x40,
	HINT_CV_PORT_HAS_SCALED_RANGE = 0x80,
	HINT_CV_PORT_IS_OPTIONAL = 0x100,
}

enum PortGroup {
	PORT_GROUP_NONE = -1,
	PORT_GROUP_MONO = -2,
	PORT_GROUP_STEREO = -3,
}

@export var name: String = ""
@export var symbol: String = ""
@export_flags(
	"CV:1",
	"Sidechain:2",
	"CV Bipolar:16",
	"CV Negative Unipolar:32",
	"CV Positive Unipolar:64",
	"CV Scaled Range:128",
	"CV Optional:256"
)
var hints: int = Hint.HINT_NONE
@export var group_id: PortGroup = PortGroup.PORT_GROUP_STEREO


static func create(
	p_name: String,
	p_symbol: String,
	p_group_id: PortGroup = PortGroup.PORT_GROUP_STEREO,
	p_hints: int = Hint.HINT_NONE
) -> CsoundDistrhoAudioPort:
	var port := CsoundDistrhoAudioPort.new()
	port.name = p_name
	port.symbol = p_symbol
	port.group_id = p_group_id
	port.hints = p_hints
	return port


func to_dict() -> Dictionary:
	return {
		"group_id": int(group_id),
		"hints": hints,
		"name": name,
		"symbol": symbol,
	}
