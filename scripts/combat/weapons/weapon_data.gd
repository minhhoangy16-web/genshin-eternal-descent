class_name WeaponData
extends Resource
## Configuration for one weapon. Each weapon is a .tres file in
## res://data/weapons/ and can be edited in the Godot Inspector.
##
## combo: Array of attack-step Dictionaries. Common keys:
##   shape   "arc" (sweep) | "line" (thrust) | "circle" (around Aether) | "point" (slam in front)
##   range   reach in px (scaled by attack_range)    arc    sweep angle (radians, for "arc")
##   width   thrust width (for "line")                offset distance of a "point" slam
##   mult    damage multiplier (x Traveler ATK x base_damage)
##   time    step duration (s)   hit_at  hit moment (s)   hits  [times] for multi-hit steps
##   chain   fraction of the step after which the next attack may chain
##   lunge   forward movement     move   how much WASD still steers (0..1)
##   kb      knockback            stagger interrupt strength (enemy poise is 0.2–0.9)
##   from/to swing angles (radians relative to aim)   thrust  forward extension (px)
##   element true = applies the Traveler's current element
##   trail   "arc" | "line" | "slam" | ""             shake / hitstop / sound / hit_sound
##   plus weapon-specific keys read by that weapon's behaviour script.
## charged: one Dictionary in the same format plus "mode" ("release" or "spin").

enum WeaponType { SWORD, CLAYMORE, POLEARM, BOW, CATALYST }

@export var weapon_id := ""
@export var weapon_name := ""
@export var weapon_type: WeaponType = WeaponType.SWORD
@export var type_label := ""
@export_multiline var description := ""
@export_multiline var normal_attack_desc := ""
@export_multiline var charged_attack_desc := ""
@export_multiline var special_desc := ""

@export_group("Stats")
@export var base_damage := 1.0
@export var attack_speed := 1.0
@export var attack_range := 1.0
@export var crit_rate_bonus := 0.0
@export var shield_damage_mult := 1.0
## Extra elemental damage while this weapon is equipped (Catalyst).
@export var elemental_damage_bonus := 0.0
@export var super_armor := false
@export var charge_time := 0.32
## 1–5 ratings shown in the weapon select screen.
@export_range(1, 5) var rating_damage := 3
@export_range(1, 5) var rating_speed := 3
@export_range(1, 5) var rating_range := 3

@export_group("Attacks")
@export var combo: Array = []
@export var charged: Dictionary = {}
## Behaviour script implementing this weapon's signature mechanics.
@export var behavior: Script

@export_group("Presentation")
@export var art := "sword"
@export var accent_color := Color(0.92, 0.76, 0.42)

@export_group("Unlocking")
@export var implemented := true
@export var unlocked_by_default := false
@export_multiline var unlock_requirement := ""
