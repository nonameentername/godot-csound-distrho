@tool
extends EditorExportPlugin
class_name CsoundDistrhoAuExportPlugin

const MODE_EXECUTABLE := 493  # Unix 0755
const PluginInstance = preload("res://addons/csound_distrho/csound_distrho_plugin_instance.gd")

var au_enabled: bool = false
var root_target_path: String = ""
var build_type: String = "release"
var plugin_info_bytes: PackedByteArray = PackedByteArray()


func _get_name() -> String:
	return "CsoundDistrhoAuExportPlugin"


func _export_begin(features: PackedStringArray, is_debug: bool, path: String, _flags: int) -> void:
	root_target_path = ProjectSettings.globalize_path(path).get_base_dir()
	build_type = "debug" if is_debug else "release"
	au_enabled = ("au" in features) and ("macos" in features)
	plugin_info_bytes = PackedByteArray()
	if au_enabled:
		plugin_info_bytes = PluginInstance.load_project_plugin_info_json()
		if not plugin_info_bytes.is_empty():
			add_file("res://distrho_plugin_info.json", plugin_info_bytes, false)


func _export_end() -> void:
	if not au_enabled:
		return

	var binary_dir := root_target_path.path_join("Contents/MacOS")
	var ui_dir := binary_dir.path_join("ui")

	var err := _move_root_files(root_target_path, ui_dir)
	if err != OK:
		push_error(
			(
				"CsoundDistrhoAuExportPlugin: failed to move Web UI files to ui/: %s"
				% error_string(err)
			)
		)
		return

	var template_base := "res://addons/csound_distrho/bin/macos/%s" % build_type
	var src_au := template_base.path_join("bin/csound-distrho.component")
	err = _copy_directory(src_au, root_target_path)
	if err != OK:
		push_error(
			(
				"CsoundDistrhoAuExportPlugin: failed to copy AU template from %s: %s"
				% [src_au, error_string(err)]
			)
		)
		return

	var provider_name := "libcsound_distrho_provider.dylib"
	var src_provider := template_base.path_join("bin").path_join(provider_name)
	if FileAccess.file_exists(src_provider):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(src_provider),
			binary_dir.path_join(provider_name),
			MODE_EXECUTABLE
		)

	var plugin_name := root_target_path.get_file().trim_suffix(".component")
	if plugin_name.is_empty():
		plugin_name = "csound-distrho"

	if plugin_name != "csound-distrho":
		var old_bin := binary_dir.path_join("csound-distrho")
		var new_bin := binary_dir.path_join(plugin_name)
		if FileAccess.file_exists(old_bin):
			DirAccess.rename_absolute(old_bin, new_bin)

	_write_info_plist(plugin_name)


func _write_info_plist(plugin_name: String) -> void:
	var info: Dictionary = {}
	if not plugin_info_bytes.is_empty():
		var parsed = JSON.parse_string(plugin_info_bytes.get_string_from_utf8())
		if parsed is Dictionary:
			info = parsed

	var display_name := str(info.get("name", plugin_name))
	var maker := str(info.get("maker", "csound-distrho"))
	var description := str(info.get("description", "Csound DISTRHO plugin"))
	var license_str := str(info.get("license", "MIT"))
	var version_str := str(info.get("version", "0.1.0"))
	var version_int := _parse_version_int(version_str)

	var input_ports = info.get("input_ports", [])
	var au_type := "aumf"
	if input_ports is Array and input_ports.is_empty():
		au_type = "aumu"

	var subtype := _normalize_fourcc(str(info.get("unique_id", "CSnd")), "CSnd")
	var manufacturer := _normalize_fourcc(str(info.get("brand_id", "CSnd")), "CSnd")
	if manufacturer == manufacturer.to_lower():
		manufacturer = "CSnd"

	var plist_lines := [
		'<?xml version="1.0" encoding="UTF-8"?>',
		'<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">',
		'<plist version="1.0">',
		"  <dict>",
		"    <key>CFBundleExecutable</key>",
		"    <string>%s</string>" % _xml_escape(plugin_name),
		"    <key>CFBundleIconFile</key>",
		"    <string></string>",
		"    <key>CFBundleIdentifier</key>",
		"    <string>studio.kx.distrho.%s</string>" % _xml_escape(plugin_name),
		"    <key>CFBundleName</key>",
		"    <string>%s</string>" % _xml_escape(plugin_name),
		"    <key>CFBundleDisplayName</key>",
		"    <string>%s</string>" % _xml_escape(display_name),
		"    <key>CFBundlePackageType</key>",
		"    <string>BNDL</string>",
		"    <key>CFBundleSignature</key>",
		"    <string>????</string>",
		"    <key>CFBundleShortVersionString</key>",
		"    <string>%s</string>" % _xml_escape(version_str),
		"    <key>CFBundleVersion</key>",
		"    <string>%s</string>" % _xml_escape(version_str),
		"    <key>NSHumanReadableCopyright</key>",
		"    <string>%s</string>" % _xml_escape(license_str),
		"    <key>NSHighResolutionCapable</key>",
		"    <true/>",
		"    <key>AudioComponents</key>",
		"    <array>",
		"      <dict>",
		"        <key>name</key>",
		"        <string>%s: %s</string>" % [_xml_escape(maker), _xml_escape(display_name)],
		"        <key>description</key>",
		"        <string>%s</string>" % _xml_escape(description),
		"        <key>factoryFunction</key>",
		"        <string>PluginAUFactory</string>",
		"        <key>type</key>",
		"        <string>%s</string>" % _xml_escape(au_type),
		"        <key>subtype</key>",
		"        <string>%s</string>" % _xml_escape(subtype),
		"        <key>manufacturer</key>",
		"        <string>%s</string>" % _xml_escape(manufacturer),
		"        <key>version</key>",
		"        <integer>%d</integer>" % version_int,
		"        <key>resourceUsage</key>",
		"        <dict>",
		"          <key>network.client</key>",
		"          <true/>",
		"          <key>temporary-exception.files.all.read-write</key>",
		"          <true/>",
		"        </dict>",
		"      </dict>",
		"    </array>",
		"  </dict>",
		"</plist>",
		"",
	]

	var plist_path := root_target_path.path_join("Contents/Info.plist")
	var plist_file := FileAccess.open(plist_path, FileAccess.WRITE)
	if plist_file != null:
		plist_file.store_string("\n".join(plist_lines))


static func _parse_version_int(version_str: String) -> int:
	var parts := version_str.split(".")
	var major := int(parts[0]) if parts.size() >= 1 else 0
	var minor := int(parts[1]) if parts.size() >= 2 else 0
	var micro := int(parts[2]) if parts.size() >= 3 else 1
	return ((major & 0xFF) << 16) | ((minor & 0xFF) << 8) | (micro & 0xFF)


static func _normalize_fourcc(value: String, fallback: String) -> String:
	var cleaned := value.strip_edges()
	if cleaned.length() == 4:
		return cleaned
	if cleaned.length() > 4:
		return cleaned.substr(0, 4)
	if cleaned.is_empty():
		return fallback
	return cleaned.rpad(4, " ")


static func _xml_escape(text: String) -> String:
	return (
		text
		. replace("&", "&amp;")
		. replace("<", "&lt;")
		. replace(">", "&gt;")
		. replace('"', "&quot;")
		. replace("'", "&apos;")
	)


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
		if (
			file.ends_with(".so")
			or file.ends_with(".dylib")
			or ".so." in file
			or dest.ends_with("/Contents/MacOS")
		):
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
