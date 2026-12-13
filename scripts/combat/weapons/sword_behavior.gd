extends "res://scripts/combat/weapons/weapon_behavior.gd"
## Sword — balanced, fast, medium reach, beginner friendly.
## Signature: steps marked "wind_blade" (the combo finisher and the charged
## slash) release a crescent of wind carrying the Traveler's element.


func on_strike(s: Dictionary, _n: int, _hits: int) -> void:
	var center: Vector2 = player.global_position + Vector2(0, -20)
	# Refinement: Triple Edge — the 3rd combo hit adds an extra slash.
	if not charged_active and index == 2 and pmod("sword_extra_slash") > 0.0:
		var extra := {"shape": "arc", "range": 120.0, "arc": 3.0, "mult": 0.6, "kb": 160.0, "stagger": 0.4, "energy": 0.5}
		if hit_shape(extra, attack_dir, center, Element.Type.NONE) > 0:
			Audio.play("hit", -4.0)
		GameState.fx("ring", center, Color(1.0, 0.95, 0.8), 110.0, 0.25)
	# Refinement: Gale Shockwave — charged slashes release a shockwave.
	if charged_active and pmod("charged_shockwave") > 0.0:
		var wave := {"shape": "circle", "range": 150.0, "mult": 1.0, "kb": 380.0, "stagger": 0.9, "energy": 1.0}
		hit_shape(wave, attack_dir, center, element())
		GameState.fx("ring", center, Element.color_of(element()), 160.0, 0.35)
	if not bool(s.get("wind_blade", false)):
		return
	spawn_projectile("blade", attack_dir,
		float(s.get("blade_speed", 900.0)),
		float(s.get("blade_life", 0.3)),
		float(s.get("blade_mult", 0.5)),
		element(),
		float(s.get("blade_radius", 40.0)),
		99)
