@tool
extends EditorExportPlugin
class_name CsoundDistrhoVst3ExportPlugin

const MODE_EXECUTABLE := 493 # Unix 0755
const PluginInstance = preload("res://addons/csound_distrho/csound_distrho_plugin_instance.gd")

var vst3_enabled: bool = false
var target_platform: String = ""
var root_target_path: String = ""
var build_type: String = "release"
var plugin_info_bytes: PackedByteArray = PackedByteArray()


func _get_name() -> String:
	return "CsoundDistrhoVst3ExportPlugin"


func _export_begin(features: PackedStringArray, is_debug: bool, path: String, _flags: int) -> void:
	target_platform = ""
	root_target_path = ProjectSettings.globalize_path(path).get_base_dir()
	build_type = "debug" if is_debug else "release"

	for platform in ["linux", "macos", "windows"]:
		if platform in features:
			target_platform = platform
			break

	vst3_enabled = ("vst3" in features) and (target_platform in ["linux", "macos", "windows"])
	plugin_info_bytes = PackedByteArray()
	if vst3_enabled:
		plugin_info_bytes = PluginInstance.load_project_plugin_info_json()
		if not plugin_info_bytes.is_empty():
			add_file("res://distrho_plugin_info.json", plugin_info_bytes, false)


func _export_end() -> void:
	if not vst3_enabled:
		return

	var arch_dir := _vst3_arch_dir(target_platform)
	var binary_dir := root_target_path.path_join("Contents").path_join(arch_dir)
	var ui_dir := binary_dir.path_join("ui")

	var err := _move_root_files(root_target_path, ui_dir)
	if err != OK:
		push_error("CsoundDistrhoVst3ExportPlugin: failed to move Web UI files to ui/: %s" % error_string(err))
		return

	var template_base := "res://addons/csound_distrho/bin/%s/%s" % [target_platform, build_type]
	var src_vst3 := template_base.path_join("bin/csound-distrho.vst3")
	err = _copy_directory(src_vst3, root_target_path)
	if err != OK:
		push_error("CsoundDistrhoVst3ExportPlugin: failed to copy VST3 template from %s: %s" % [src_vst3, error_string(err)])
		return

	var provider_name := _provider_filename(target_platform)
	var src_provider := template_base.path_join("bin").path_join(provider_name)
	if FileAccess.file_exists(src_provider):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(src_provider),
			binary_dir.path_join(provider_name),
			MODE_EXECUTABLE
		)

	var plugin_name := root_target_path.get_file().trim_suffix(".vst3")
	if not plugin_name.is_empty() and plugin_name != "csound-distrho":
		var ext := _vst3_binary_extension(target_platform)
		var old_bin := binary_dir.path_join("csound-distrho" + ext)
		var new_bin := binary_dir.path_join(plugin_name + ext)
		if FileAccess.file_exists(old_bin):
			DirAccess.rename_absolute(old_bin, new_bin)

		if target_platform == "macos":
			var plist_path := root_target_path.path_join("Contents/Info.plist")
			if FileAccess.file_exists(plist_path):
				var plist := FileAccess.get_file_as_string(plist_path)
				plist = plist.replace("<string>csound-distrho</string>", "<string>%s</string>" % plugin_name)
				plist = plist.replace("studio.kx.distrho.csound-distrho", "studio.kx.distrho.%s" % plugin_name)
				var plist_file := FileAccess.open(plist_path, FileAccess.WRITE)
				if plist_file != null:
					plist_file.store_string(plist)


static func _vst3_arch_dir(platform: String) -> String:
	match platform:
		"windows":
			return "x86_64-win"
		"macos":
			return "MacOS"
		_:
			return "x86_64-linux"


static func _vst3_binary_extension(platform: String) -> String:
	match platform:
		"windows":
			return ".vst3"
		"macos":
			return ""
		_:
			return ".so"


static func _provider_filename(platform: String) -> String:
	match platform:
		"windows":
			return "csound_distrho_provider.dll"
		"macos":
			return "libcsound_distrho_provider.dylib"
		_:
			return "libcsound_distrho_provider.so"


static func _copy_directory(src: String, dest: String) -> Error:
	var err := DirAccess.make_dir_recursive_absolute(dest)
	if err != OK and err != ERR_ALREADY_EXISTS:
		return err

	var src_root_abs := ProjectSettings.globalize_path(src)
	if OS.get_name().to_lower() != "windows":
		var output := []
		var code := OS.execute("cp", ["-a", src_root_abs.path_join("."), dest], output, true)
		if code == 0:
			return OK

	var src_dir := DirAccess.open(src)
	if src_dir == null:
		return DirAccess.get_open_error()

	for directory in src_dir.get_directories():
		err = _copy_directory(src.path_join(directory), dest.path_join(directory))
		if err != OK:
			return err

	for file in src_dir.get_files():
		var src_abs := ProjectSettings.globalize_path(src.path_join(file))
		var dst_abs := dest.path_join(file)
		var mode := -1
		if file.ends_with(".so") or file.ends_with(".dylib") or ".so." in file or dest.ends_with("/Contents/MacOS"):
			mode = MODE_EXECUTABLE
		err = DirAccess.copy_absolute(src_abs, dst_abs, mode)
		if err != OK:
			return err

	return OK


static func _move_root_files(src: String, dest: String) -> Error:
	var err := DirAccess.make_dir_recursive_absolute(dest)
	if err != OK and err != ERR_ALREADY_EXISTS:
		return err

	var src_dir := DirAccess.open(src)
	if src_dir == null:
		return DirAccess.get_open_error()

	for file in src_dir.get_files():
		err = DirAccess.rename_absolute(src.path_join(file), dest.path_join(file))
		if err != OK:
			return err

	return OK
