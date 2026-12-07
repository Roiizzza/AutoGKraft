extends RefCounted
## Himmel, Licht, Nebel und Schatten in einem Aufruf: World.build(self, "tag")
## Stimmungen: tag, abend, nacht, nebel, wueste. Eigene Farben: World.build(self, "tag", {"fog": Color(..)})
## Schluessel: sky_top, horizon, ground, sun, sun_energy, sun_rotation (Grad), ambient, fog, fog_density, exposure

const PRESETS := {
	"tag": {"sky_top": "#2f63b0", "horizon": "#9db4c8", "ground": "#2a3440", "sun": "#fff1d6", "sun_energy": 1.0,
		"sun_rotation": Vector3(-50, -35, 0), "ambient": 0.35, "fog": "#9db4c8", "fog_density": 0.004},
	"abend": {"sky_top": "#3a2f6b", "horizon": "#f0905a", "ground": "#2a2230", "sun": "#ffb070", "sun_energy": 1.1,
		"sun_rotation": Vector3(-12, -60, 0), "ambient": 0.3, "fog": "#c27a5a", "fog_density": 0.006},
	"nacht": {"sky_top": "#050816", "horizon": "#1b2848", "ground": "#05070d", "sun": "#8fa8ff", "sun_energy": 0.35,
		"sun_rotation": Vector3(-40, 30, 0), "ambient": 0.25, "fog": "#0b1220", "fog_density": 0.015},
	"nebel": {"sky_top": "#7e8a96", "horizon": "#b8c0c8", "ground": "#4b525a", "sun": "#e8eef4", "sun_energy": 0.7,
		"sun_rotation": Vector3(-60, -20, 0), "ambient": 0.5, "fog": "#b8c0c8", "fog_density": 0.03},
	"wueste": {"sky_top": "#4a8fd0", "horizon": "#f2dcae", "ground": "#8a6f46", "sun": "#fff3d0", "sun_energy": 1.3,
		"sun_rotation": Vector3(-65, -25, 0), "ambient": 0.45, "fog": "#f2dcae", "fog_density": 0.006},
}


static func build(root: Node3D, preset := "tag", overrides := {}) -> void:
	var p: Dictionary = PRESETS.get(preset, PRESETS["tag"]).duplicate()
	p.merge(overrides, true)
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(p["sky_top"])
	sky_material.sky_horizon_color = Color(p["horizon"])
	sky_material.ground_horizon_color = Color(p["horizon"])
	sky_material.ground_bottom_color = Color(p["ground"])
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = float(p["ambient"])
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(p["fog"])
	env.fog_density = float(p["fog_density"])
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_bloom = 0.1
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	root.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(p["sun"])
	sun.light_energy = float(p["sun_energy"])
	sun.rotation_degrees = p["sun_rotation"]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	root.add_child(sun)
