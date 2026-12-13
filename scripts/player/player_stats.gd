class_name PlayerStats
extends Resource
## Configurable Traveler stats. The base values live in
## res://data/characters/aether_base_stats.tres (editable in the Godot
## Inspector). Each run duplicates this resource so blessings/upgrades can
## modify it without touching the saved file.

@export var max_hp := 100.0
@export var attack := 22.0
@export var attack_speed := 1.0
@export_range(0.0, 1.0) var crit_rate := 0.1
@export var crit_damage := 0.6
@export var move_speed := 360.0
@export var elemental_bonus := 0.0
@export var energy_recharge := 1.0
@export var dash_cooldown := 0.25
@export_range(0.0, 0.9) var damage_reduction := 0.0
@export var skill_cooldown := 4.5
@export var burst_cost := 60.0
@export var reaction_bonus := 0.0
