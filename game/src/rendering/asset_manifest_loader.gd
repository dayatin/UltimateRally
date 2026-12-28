class_name AssetManifestLoader
extends RefCounted

const DEFAULT_MANIFEST_PATH: String = "res://assets/LICENSES.json"
const ALLOWED_COMMERCIAL_LICENSES: Array[String] = [
	"CC0-1.0",
	"CC-BY-4.0",
	"MIT",
	"Apache-2.0",
	"OFL-1.1",
	"PROPRIETARY-OWNED",
]


static func is_license_allowed(license_id: String) -> bool:
	return license_id in ALLOWED_COMMERCIAL_LICENSES


static func load_manifest(path: String = DEFAULT_MANIFEST_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": "Manifest file not found: %s" % path, "assets": []}
	var raw: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return {"error": "Invalid JSON in manifest: %s" % path, "assets": []}
	return parsed as Dictionary


static func validate_entries(manifest: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var assets: Variant = manifest.get("assets", [])
	if not (assets is Array):
		errors.append("'assets' field must be an Array")
		return errors

	for item: Variant in (assets as Array):
		if not (item is Dictionary):
			errors.append("Asset entry must be a Dictionary")
			continue
		var entry: Dictionary = item as Dictionary
		var asset_path: String = str(entry.get("path", ""))
		var lic: String = str(entry.get("license", ""))
		if asset_path.is_empty():
			errors.append("Asset entry missing 'path'")
		if not is_license_allowed(lic):
			errors.append("Disallowed or non-commercial license '%s' on '%s'" % [lic, asset_path])
	return errors


static func build_attribution_credits(manifest: Dictionary) -> String:
	var lines: Array[String] = []
	var assets: Variant = manifest.get("assets", [])
	if not (assets is Array):
		return ""
	for item: Variant in (assets as Array):
		if not (item is Dictionary):
			continue
		var entry: Dictionary = item as Dictionary
		var lic: String = str(entry.get("license", ""))
		var author: String = str(entry.get("author", "Unknown"))
		var title: String = str(entry.get("name", entry.get("path", "Asset")))
		if lic != "PROPRIETARY-OWNED":
			lines.append("%s — %s (%s)" % [title, author, lic])
	return "\n".join(lines)
