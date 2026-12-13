extends Node2D
## Something Aether can use with E: chamber doors, reward orbs, the healing
## Statue of the Seven, Marjorie's shop stall and treasure chests.
## The run room checks distance each frame and calls use() on E.

var kind := "door"  # door / reward / fountain / merchant / chest / npc
var npc_id := ""  # npc: who is standing here (event chambers)
var enabled := true
var used_up := false
var radius := 100.0
var node_data: Dictionary = {}  # door: the map node behind it
var link_index := -1
var reward_kind := ""
var provider := ""
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func in_range(pos: Vector2) -> bool:
	return enabled and not used_up and global_position.distance_to(pos) <= radius


func prompt() -> String:
	match kind:
		"door":
			return "[E]  Enter — " + RewardIcons.node_name(node_data)
		"reward":
			return "[E]  Claim — " + RewardIcons.reward_name(reward_kind, provider)
		"fountain":
			return "[E]  Pray at the Statue of the Seven (heal 40%)"
		"merchant":
			return "[E]  Browse Marjorie's stall"
		"chest":
			return "[E]  Open the treasure chest"
		"npc":
			return "[E]  Talk to " + str(NpcArt.info(npc_id)["name"])
	return "[E]"


func _draw() -> void:
	match kind:
		"door":
			_draw_door()
		"reward":
			_draw_reward()
		"fountain":
			_draw_statue()
		"merchant":
			_draw_merchant()
		"chest":
			_draw_chest()
		"npc":
			NpcArt.draw_npc(self, npc_id, _t)


func _draw_door() -> void:
	var stone := Color(0.55, 0.57, 0.62)
	var col := RewardIcons.node_color(node_data)
	Art.shadow(self, Vector2(0, 4), 80.0, 0.3)
	# Portal / gate
	var inner := PackedVector2Array([Vector2(-46, 0), Vector2(-46, -110), Vector2(-30, -138), Vector2(0, -150), Vector2(30, -138), Vector2(46, -110), Vector2(46, 0)])
	if enabled:
		draw_colored_polygon(inner, Color(col, 0.35))
		for i in 3:
			var a0 := _t * 2.0 + float(i) * TAU / 3.0
			draw_arc(Vector2(0, -70), 30.0 + 8.0 * float(i), a0, a0 + 2.0, 16, Color(col.lightened(0.3), 0.7), 3.0)
	else:
		draw_colored_polygon(inner, Color(0.06, 0.07, 0.1, 0.9))
		for x in [-30.0, -10.0, 10.0, 30.0]:
			draw_line(Vector2(x, -2), Vector2(x, -132), Color(0.35, 0.36, 0.4), 5.0)
	# Stone frame
	Art.poly_o(self, PackedVector2Array([Vector2(-66, 0), Vector2(-66, -120), Vector2(-50, -120), Vector2(-50, 0)]), stone)
	Art.poly_o(self, PackedVector2Array([Vector2(50, 0), Vector2(50, -120), Vector2(66, -120), Vector2(66, 0)]), stone)
	draw_arc(Vector2(0, -112), 58.0, PI, TAU, 24, Art.OUTLINE, 18.0)
	draw_arc(Vector2(0, -112), 58.0, PI, TAU, 24, stone, 13.0)
	# Reward icon floating above
	var bob := sin(_t * 2.5) * 4.0
	RewardIcons.draw_node_icon(self, Vector2(0, -205 + bob), node_data, 26.0)
	if not enabled:
		draw_circle(Vector2(0, -205 + bob), 29.0, Color(0, 0, 0, 0.45))


func _draw_reward() -> void:
	var col := RewardIcons.reward_color(reward_kind, provider)
	var bob := sin(_t * 3.0) * 6.0
	Art.shadow(self, Vector2.ZERO, 34.0, 0.3)
	for i in 8:
		var a := _t * 0.8 + float(i) * TAU / 8.0
		draw_line(Vector2(0, -60 + bob) + Vector2.from_angle(a) * 40.0, Vector2(0, -60 + bob) + Vector2.from_angle(a) * 62.0, Color(col, 0.35), 3.0)
	draw_circle(Vector2(0, -60 + bob), 44.0, Color(col, 0.15))
	RewardIcons.draw_reward_icon(self, Vector2(0, -60 + bob), reward_kind, provider, 30.0)


func _draw_statue() -> void:
	var stone := Color(0.62, 0.66, 0.7)
	var glow := Color(0.45, 1.0, 0.8)
	Art.shadow(self, Vector2.ZERO, 90.0, 0.35)
	Art.ellipse_o(self, Vector2(0, -8), 90.0, 32.0, Color(0.42, 0.45, 0.5))
	Art.ellipse_o(self, Vector2(0, -20), 64.0, 22.0, stone)
	Art.poly_o(self, PackedVector2Array([Vector2(-26, -24), Vector2(26, -24), Vector2(20, -120), Vector2(-20, -120)]), stone)
	Art.poly_o(self, PackedVector2Array([Vector2(-20, -110), Vector2(-90, -160), Vector2(-70, -120), Vector2(-24, -92)]), stone.lightened(0.1))
	Art.poly_o(self, PackedVector2Array([Vector2(20, -110), Vector2(24, -92), Vector2(70, -120), Vector2(90, -160)]), stone.lightened(0.1))
	Art.ellipse_o(self, Vector2(0, -134), 16.0, 18.0, stone)
	var power: float = 0.25 if used_up else 0.7 + 0.3 * sin(_t * 3.0)
	draw_circle(Vector2(0, -78), 26.0, Color(glow, 0.2 * power))
	draw_circle(Vector2(0, -78), 13.0, Color(glow, power))


func _draw_merchant() -> void:
	Art.shadow(self, Vector2(0, 4), 110.0, 0.3)
	# Stall table with wares
	Art.poly_o(self, PackedVector2Array([Vector2(-110, -10), Vector2(110, -10), Vector2(110, -58), Vector2(-110, -58)]), Color(0.5, 0.33, 0.2))
	for i in 5:
		var x := -84.0 + float(i) * 42.0
		var ware: Color = [Color(1.0, 0.8, 0.35), Color(0.6, 0.85, 1.0), Color(1.0, 0.5, 0.5), Color(0.6, 1.0, 0.6), Color(0.85, 0.6, 1.0)][i]
		draw_circle(Vector2(x, -66), 9.0, ware)
	# Merchant (Marjorie)
	Art.poly_o(self, PackedVector2Array([Vector2(-14, -60), Vector2(14, -60), Vector2(18, -108), Vector2(-18, -108)]), Color(0.25, 0.55, 0.55))
	Art.ellipse_o(self, Vector2(0, -122), 13.0, 14.0, Color(1.0, 0.86, 0.74))
	Art.ellipse(self, Vector2(0, -132), 15.0, 9.0, Color(0.55, 0.32, 0.2))
	# Awning
	for i in 6:
		var x0 := -130.0 + float(i) * 43.3
		var c: Color = Color(0.95, 0.9, 0.82) if i % 2 == 0 else Color(0.2, 0.55, 0.6)
		draw_colored_polygon(PackedVector2Array([Vector2(x0, -170), Vector2(x0 + 43.3, -170), Vector2(x0 + 43.3, -150), Vector2(x0, -150)]), c)
	draw_line(Vector2(-120, -150), Vector2(-120, -10), Color(0.4, 0.28, 0.18), 5.0)
	draw_line(Vector2(120, -150), Vector2(120, -10), Color(0.4, 0.28, 0.18), 5.0)
	RewardIcons.draw_node_icon(self, Vector2(0, -205 + sin(_t * 2.0) * 4.0), {"type": "shop"}, 22.0)


func _draw_chest() -> void:
	Art.shadow(self, Vector2.ZERO, 60.0, 0.3)
	var wood := Color(0.55, 0.32, 0.15)
	var gold := Color(1.0, 0.82, 0.38)
	Art.poly_o(self, PackedVector2Array([Vector2(-50, 0), Vector2(50, 0), Vector2(50, -48), Vector2(-50, -48)]), wood)
	if used_up:
		Art.poly_o(self, PackedVector2Array([Vector2(-50, -48), Vector2(50, -48), Vector2(46, -86), Vector2(-46, -86)]), wood.lightened(0.15))
	else:
		Art.poly_o(self, PackedVector2Array([Vector2(-52, -46), Vector2(52, -46), Vector2(48, -76), Vector2(-48, -76)]), wood.lightened(0.15))
		draw_circle(Vector2(0, -60), 40.0 + sin(_t * 3.0) * 3.0, Color(gold, 0.12))
	draw_rect(Rect2(-50, -30, 100, 6), gold)
	draw_rect(Rect2(-8, -54, 16, 20), gold)
