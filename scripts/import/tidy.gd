@tool
extends EditorScenePostImport
## Runs once, when Godot imports a model. Plain materials that differ only in which features they happen to use are given the same ones.
## The engine then needs a few shaders for the whole town instead of dozens, and the first start is quicker.

## For shadows the engine makes every model a second time, with fewer corners. That helps with houses and streets. Leaves, glass and whatever has two sides cannot use it, and for loose things, stones, trees and the plainer copies for far away it hardly matters.
## Those go without: the picture is the same to the last dot, and the finished game is about 17 MB smaller to download.
const SECOND := ["town", "level", "ship", "drains", "jungle", "farm", "vehicles"]


func _post_import(scene: Node) -> Object:
	var seen := {}; var keep: bool = SECOND.has(get_source_file().get_file().get_basename())
	for g: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if g.mesh == null: continue
		for i in g.mesh.get_surface_count():
			var m := g.mesh.surface_get_material(i) as BaseMaterial3D
			if m and not seen.has(m): seen[m] = true; _tidy(m)
	for g: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if g.mesh is ArrayMesh and g.mesh.shadow_mesh and (not keep or String(g.name).contains("__") or not _helps(g.mesh)): g.mesh.shadow_mesh = null
	return scene


func _tidy(m: BaseMaterial3D) -> void:
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; m.texture_repeat = true; m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	if m.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL or m.clearcoat_enabled or m.anisotropy_enabled or m.refraction_enabled: return
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED: m.normal_enabled = true		# without a picture of bumps this means: flat
	if m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED: m.cull_mode = BaseMaterial3D.CULL_BACK if not String(m.resource_name).to_lower().contains("cloth") else m.cull_mode
	m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = false


## Is there anything in it that could use the second set?
func _helps(m: Mesh) -> bool:
	for i in m.get_surface_count(): var a := m.surface_get_material(i) as BaseMaterial3D; if a == null or (a.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and a.cull_mode == BaseMaterial3D.CULL_BACK): return true
	return false
