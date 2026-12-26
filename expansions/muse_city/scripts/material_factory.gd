class_name MuseMaterialFactory
extends RefCounted
## Texture-backed PBR materials. Textures are original procedural PNGs (PIL noise, see assets/provenance).
## Roughness maps are wired where generated. Emission is subtle and bounded (<=0.6), never animated/strobing.
const TEX := "res://expansions/muse_city/assets/textures/"
static var _cache: Dictionary = {}
static func _tex(name: String) -> Texture2D:
    var path: String = TEX + name
    if ResourceLoader.exists(path):
        var t: Texture2D = load(path) as Texture2D
        return t
    return null
static func mat(key: String, albedo: Color, rough: float = 0.85, metallic: float = 0.0, emission: float = 0.0) -> StandardMaterial3D:
    if _cache.has(key):
        return _cache[key] as StandardMaterial3D
    var m := StandardMaterial3D.new()
    m.albedo_color = albedo
    m.roughness = clampf(rough, 0.05, 1.0)
    m.metallic = clampf(metallic, 0.0, 1.0)
    if emission > 0.0:
        m.emission_enabled = true
        m.emission = albedo
        m.emission_energy_multiplier = clampf(emission, 0.0, 0.6)
    _cache[key] = m
    return m
static func textured(key: String, albedo_tex: String, rough_tex: String, tint: Color, uv_scale: float = 1.0, metallic: float = 0.0) -> StandardMaterial3D:
    if _cache.has(key):
        return _cache[key] as StandardMaterial3D
    var m := StandardMaterial3D.new()
    m.albedo_color = tint
    var at: Texture2D = _tex(albedo_tex)
    if at != null:
        m.albedo_texture = at
    if rough_tex != "":
        var rt: Texture2D = _tex(rough_tex)
        if rt != null:
            m.roughness_texture = rt
            m.roughness = 1.0
    else:
        m.roughness = 0.9
    m.metallic = metallic
    m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
    if key != "heli":
        m.uv1_triplanar = true
        m.uv1_world_triplanar = true
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    _cache[key] = m
    return m
static func asphalt() -> StandardMaterial3D: return textured("asphalt", "asphalt_albedo.png", "asphalt_rough.png", Color(0.83,0.87,0.94), 0.35)
static func sidewalk() -> StandardMaterial3D: return textured("sidewalk", "sidewalk_albedo.png", "sidewalk_rough.png", Color(0.70,0.72,0.74), 0.35)
static func brick(v: int) -> StandardMaterial3D: return textured("brick%d" % v, "brick_albedo.png", "brick_rough.png", Color(1, 1, 1).darkened(0.05 * float(v % 3)), 0.45)
static func stone(v: int) -> StandardMaterial3D: return textured("stone%d" % v, "stone_albedo.png", "", Color(1, 1, 1).darkened(0.04 * float(v % 3)), 0.32)
static func grass() -> StandardMaterial3D: return textured("grass", "grass_albedo.png", "", Color(0.85,0.89,0.82), 0.38)
static func plaza() -> StandardMaterial3D: return textured("plaza", "plaza_albedo.png", "", Color(0.78,0.76,0.73), 0.30)
static func quay() -> StandardMaterial3D: return textured("quay", "quay_albedo.png", "", Color(1, 1, 1), 0.05)
static func metal(v: int) -> StandardMaterial3D: return textured("metal%d" % v, "metal_albedo.png", "metal_rough.png", Color(1, 1, 1).darkened(0.05 * float(v % 3)), 0.2, 0.55)
static func skyglass(v: int) -> StandardMaterial3D:
    var tints: Array[Color] = [Color(0.92, 0.98, 1.05), Color(0.85, 0.94, 1.0), Color(0.95, 1.0, 0.98), Color(0.88, 0.92, 1.02)]
    var m: StandardMaterial3D = textured("glass%d" % v, "glass_albedo.png", "glass_rough.png", tints[v % 4], 0.20, 0.35)
    return m
static func concrete(v: int) -> StandardMaterial3D: return stone(v)
static func heli_livery() -> StandardMaterial3D: return textured("heli", "heli_albedo.png", "", Color(1, 1, 1), 1.0, 0.25)
