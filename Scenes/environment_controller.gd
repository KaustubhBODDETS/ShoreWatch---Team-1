extends WorldEnvironment

@export var sun_light: DirectionalLight3D
@export var fog_decay_curve: Curve

# Baseline values captured directly from your Inspector settings
var base_bg_energy: float = 1.0
var base_ambient_color: Color = Color.WHITE
var base_fog_density: float = 0.01
var base_fog_color: Color = Color(0.5, 0.5, 0.5)

func _ready() -> void:
	add_to_group("environment_controller")
	if not sun_light:
		sun_light = get_parent().find_child("SunLight", true, false)

	if environment:
		environment = environment.duplicate()
		# Store your original scene setup as the starting baseline
		base_bg_energy = environment.background_energy_multiplier
		base_ambient_color = environment.ambient_light_color
		base_fog_density = environment.fog_density
		base_fog_color = environment.fog_light_color

	update_time_of_day(0.0)


func update_time_of_day(progress: float) -> void:
	if not environment:
		return

	# =========================================================
	# 1. SUNLIGHT: WARM ORANGE GLOW WITH SOFT INCREMENTS
	# =========================================================
	if sun_light:
		# Low morning angle: -10 deg at dawn -> 12 deg at full 6:00 AM (keeps shadows long and soft)
		var sun_pitch = lerp(-10.0, 12.0, progress)
		var sun_yaw = lerp(-55.0, -20.0, progress)
		sun_light.rotation_degrees = Vector3(sun_pitch, sun_yaw, 0.0)

		if progress < 0.667: # 00:00 - 04:00 (Original baseline)
			sun_light.light_energy = 0.0
			sun_light.light_color = Color(1.0, 0.55, 0.25)
		elif progress < 0.85: # 04:00 - 05:06 (Subtle warm amber rim)
			var dawn_t = (progress - 0.667) / 0.183
			# Very soft fade in capped at 0.35 energy
			sun_light.light_energy = lerp(0.0, 0.35, ease(dawn_t, 2.0))
			# Deep warm orange hue
			sun_light.light_color = Color(1.0, 0.50, 0.20)
		else: # 05:06 - 06:00 (Golden sunrise transition)
			var morn_t = (progress - 0.85) / 0.15
			# Gentle climb to 0.75 max energy (prevents harsh brightness)
			sun_light.light_energy = lerp(0.35, 0.75, ease(morn_t, 1.4))
			# Shifts smoothly from warm orange to a soft golden peach
			sun_light.light_color = Color(1.0, 0.50, 0.20).lerp(Color(1.0, 0.72, 0.45), morn_t)

	# =========================================================
	# 2. SKY & AMBIENT LIGHT
	# =========================================================
	if progress < 0.667:
		environment.background_energy_multiplier = base_bg_energy
		environment.ambient_light_color = base_ambient_color
	else:
		var morn_t = (progress - 0.667) / 0.333
		var smooth_t = ease(morn_t, 1.5)
		
		# Modest ambient boost (only 25% higher than baseline) to keep contrast balanced
		environment.background_energy_multiplier = lerp(base_bg_energy, base_bg_energy * 1.25, smooth_t)
		# Ambient color picks up a soft warm tint
		environment.ambient_light_color = base_ambient_color.lerp(Color(0.95, 0.85, 0.78), smooth_t * 0.5)

	# =========================================================
	# 3. FOG: WARM MORNING HAZE
	# =========================================================
	if environment.fog_enabled:
		var multiplier := 1.0
		if fog_decay_curve:
			multiplier = fog_decay_curve.sample(progress)
		else:
			if progress < 0.667:
				multiplier = 1.0
			else:
				var fog_t = (progress - 0.667) / 0.333
				# Retains a light 25% morning mist so it doesn't look barren
				multiplier = lerp(1.0, 0.25, ease(fog_t, 1.5))

		environment.fog_density = base_fog_density * multiplier

		# Fog catches the warm golden orange light as it thins
		if progress < 0.667:
			environment.fog_light_color = base_fog_color
		else:
			var fog_t = (progress - 0.667) / 0.333
			var warm_fog_color = Color(0.95, 0.65, 0.45)
			environment.fog_light_color = base_fog_color.lerp(warm_fog_color, ease(fog_t, 1.3) * 0.7)
