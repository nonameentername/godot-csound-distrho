@tool
extends EditorExportPlugin
class_name CsoundDistrhoLv2ExportPlugin

const MODE_EXECUTABLE := 493 # Unix 0755
const PluginInstance = preload("res://addons/csound_distrho/csound_distrho_plugin_instance.gd")

var lv2_enabled: bool = false
var host_platform: String = ""
var target_platform: String = ""
var target_path: String = ""
var build_type: String = "release"
var plugin_info_bytes: PackedByteArray = PackedByteArray()


func _get_name() -> String:
	return "CsoundDistrhoLv2ExportPlugin"


func _export_begin(features: PackedStringArray, is_debug: bool, path: String, _flags: int) -> void:
	host_platform = OS.get_name().to_lower()
	target_platform = ""
	target_path = ProjectSettings.globalize_path(path).get_base_dir()
	build_type = "debug" if is_debug else "release"

	for platform in ["linux", "macos", "windows"]:
		if platform in features:
			target_platform = platform
			break

	lv2_enabled = ("lv2" in features) and (target_platform in ["linux", "macos", "windows"])
	plugin_info_bytes = PackedByteArray()
	if lv2_enabled:
		plugin_info_bytes = PluginInstance.load_project_plugin_info_json()
		if not plugin_info_bytes.is_empty():
			add_file("res://distrho_plugin_info.json", plugin_info_bytes, false)


func _export_end() -> void:
	if not lv2_enabled:
		return

	var ui_dir := target_path.path_join("ui")
	var err := _move_root_files(target_path, ui_dir)
	if err != OK:
		push_error("CsoundDistrhoLv2ExportPlugin: failed to move Web UI files to ui/: %s" % error_string(err))
		return

	var template_base := "res://addons/csound_distrho/bin/%s/%s" % [target_platform, build_type]
	var src_lv2 := template_base.path_join("bin/csound-distrho.lv2")
	err = _copy_directory(src_lv2, target_path)
	if err != OK:
		push_error("CsoundDistrhoLv2ExportPlugin: failed to copy LV2 template from %s: %s" % [src_lv2, error_string(err)])
		return

	# Copy the Godot PCK resource provider library alongside the plugin binary.
	var provider_name := _provider_filename(target_platform)
	var src_provider := template_base.path_join("bin").path_join(provider_name)
	if FileAccess.file_exists(src_provider):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(src_provider),
			target_path.path_join(provider_name),
			MODE_EXECUTABLE
		)

	# Generate LV2 TTL metadata using the host platform's lv2_ttl_generator.
	_generate_ttl()


func _generate_ttl() -> void:
	var plugin_ext := _library_extension(target_platform)
	var host_ext := _library_extension(host_platform)

	var host_base := "res://addons/csound_distrho/bin/%s/%s" % [host_platform, build_type]
	var generator_res := host_base.path_join("lv2_ttl_generator" + (".exe" if host_platform == "windows" else ""))
	var host_dsp_res := host_base.path_join("bin/csound-distrho.lv2/csound-distrho_dsp." + host_ext)

	if not FileAccess.file_exists(generator_res) or not FileAccess.file_exists(host_dsp_res):
		return

	var generator_abs := ProjectSettings.globalize_path(generator_res)
	if host_platform != "windows":
		FileAccess.set_unix_permissions(generator_abs, MODE_EXECUTABLE)

	var host_dsp_dir := ProjectSettings.globalize_path(host_dsp_res.get_base_dir())
	var temp_info_path := host_dsp_dir.path_join("distrho_plugin_info.json")
	var wrote_temp_info := false
	if not plugin_info_bytes.is_empty():
		var info_file := FileAccess.open(temp_info_path, FileAccess.WRITE)
		if info_file != null:
			info_file.store_buffer(plugin_info_bytes)
			info_file.close()
			wrote_temp_info = true
	elif FileAccess.file_exists("res://distrho_plugin_info.json"):
		if DirAccess.copy_absolute(
			ProjectSettings.globalize_path("res://distrho_plugin_info.json"),
			temp_info_path
		) == OK:
			wrote_temp_info = true

	var old_path := OS.get_environment("PATH")
	if host_platform == "windows":
		var win_dsp_dir := host_dsp_dir.replace("/", "\\")
		OS.set_environment("PATH", win_dsp_dir + ";" + old_path)

	var output := []
	var code := OS.execute(
		generator_abs,
		[ProjectSettings.globalize_path(host_dsp_res), target_path, plugin_ext],
		output,
		true
	)

	if host_platform == "windows":
		OS.set_environment("PATH", old_path)

	if wrote_temp_info and FileAccess.file_exists(temp_info_path):
		DirAccess.remove_absolute(temp_info_path)

	if code != 0:
		push_warning("CsoundDistrhoLv2ExportPlugin: lv2_ttl_generator exited with %d: %s" % [code, "\n".join(output)])
		return

	# Ensure manifest.ttl declares the target platform's native LV2 UI type when cross-exporting.
	var manifest_path := target_path.path_join("manifest.ttl")
	if FileAccess.file_exists(manifest_path):
		var target_ui := _lv2_ui_type(target_platform)
		var content := FileAccess.get_file_as_string(manifest_path)
		content = content.replace("ui:X11UI", target_ui).replace("ui:WindowsUI", target_ui).replace("ui:CocoaUI", target_ui)
		var out_file := FileAccess.open(manifest_path, FileAccess.WRITE)
		if out_file != null:
			out_file.store_string(content)


static func _lv2_ui_type(platform: String) -> String:
	match platform:
		"windows":
			return "ui:WindowsUI"
		"macos":
			return "ui:CocoaUI"
		_:
			return "ui:X11UI"


static func _library_extension(platform: String) -> String:
	match platform:
		"windows":
			return "dll"
		"macos":
			return "dylib"
		_:
			return "so"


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
		if file.ends_with(".so") or file.ends_with(".dylib") or ".so." in file:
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
