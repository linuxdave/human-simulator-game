extends RefCounted
## Configuration container for res://expansions/giants/.
## Standalone — no class_name, no autoload required.

static func create_default() -> Dictionary:
	return {
		# Global per-player controls
		"enabled": true,
		"opted_out": false,
		"ocean_enabled": true,
		"forest_enabled": true,
		"enable_ocean": true,
		"enable_forest": true,

		# Companion & NPC safety controls
		# Friendly NPCs are always excluded automatically; set true to additionally
		# require explicit pet/companion opt-in metadata or group membership.
		"require_companion_opt_in": false,

		# Ocean Leviathan (~84m Pelagic Monarch) parameters
		# Tuned to work reliably at 11.4m max terrain depth (e.g. dedicated mainland
		# southeast lane: radius 245m, offshore 115m) while still rejecting shallow water & land.
		"ocean_zones": ["deep", "abyss", "open_ocean", "pelagic", "ocean", "giants_lane", "se_lane", "southeast_lane"],
		"disallowed_ocean_zones": ["shore", "shallow", "beach", "land", "harbor", "enormouth", "hunt"],
		"min_ocean_depth": 8.5,
		"min_offshore_distance": 55.0,
		"min_land_distance": 45.0,
		"ocean_seabed_clearance_m": 1.2,
		"ocean_hull_draft_m": 5.5,
		"ocean_eligible_dwell_s": 2.0,
		"ocean_silhouette_duration_s": 5.5,
		"ocean_approach_duration_s": 5.5,
		"ocean_gulp_duration_s": 4.4,
		"ocean_spit_duration_s": 3.2,
		"ocean_retreat_duration_s": 3.0,
		"ocean_cooldown_s": 45.0,
		"ocean_retreat_cooldown_s": 12.0,
		"ocean_cancel_cooldown_s": 12.0,
		"ocean_retreat_escape_dist_m": 18.0,
		"ocean_silhouette_dist_m": 128.0,
		"ocean_approach_dist_m": 76.0,
		# Its snout is 35 m ahead of its middle. Closer than this it does not come while the player's own camera is still in use.
		"ocean_gulp_start_dist_m": 62.0,
		# The part of the spit during which the player is in the air (0..1).
		"ocean_spit_flight": Vector2(0.0, 1.0),

		# Forest Guardian (~17.5m Elder Canopy Warden) parameters
		"forest_eligible_dwell_s": 2.0,
		"forest_lurk_duration_s": 5.0,
		"forest_stalk_duration_s": 5.0,
		"forest_tumble_duration_s": 2.4,
		"forest_teleport_duration_s": 1.2,
		"forest_retreat_duration_s": 2.5,
		"forest_cooldown_s": 45.0,
		"forest_retreat_cooldown_s": 10.0,
		"forest_cancel_cooldown_s": 10.0,
		"forest_retreat_escape_dist_m": 14.0,
		"forest_lurk_dist_m": 46.0,
		"forest_stalk_dist_m": 18.0,

		# Presentation & audio
		"audio_enabled": true,
		"camera_rumble_scale": 1.0,
		"deterministic_seed": 20261226,
	}


static func merge(base_cfg: Dictionary, overrides: Dictionary) -> Dictionary:
	var out: Dictionary = base_cfg.duplicate(true)
	for key in overrides.keys():
		out[key] = overrides[key]
	if overrides.has("ocean_enabled") and not overrides.has("enable_ocean"):
		out["enable_ocean"] = bool(overrides["ocean_enabled"])
	elif overrides.has("enable_ocean") and not overrides.has("ocean_enabled"):
		out["ocean_enabled"] = bool(overrides["enable_ocean"])
	if overrides.has("forest_enabled") and not overrides.has("enable_forest"):
		out["enable_forest"] = bool(overrides["forest_enabled"])
	elif overrides.has("enable_forest") and not overrides.has("forest_enabled"):
		out["forest_enabled"] = bool(overrides["enable_forest"])
	return out
