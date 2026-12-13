extends Node2D
## Something in the Mondstadt hub that the Traveler can use with E:
##   statue   Statue of the Seven (permanent upgrades)
##   gate     Domain Gate (choose weapon + element, start a descent)
##   npc      a resident (npc_id) to talk to
## Drawn procedurally; glows a little more as the player progresses.

var kind := "npc"
var npc_id := ""
var radius := 120.0
var glow := 0.0  # 0..1, set by the hub from progression
var golden := false
var facing := 1.0
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func in_range(pos: Vector2) -> bool:
	return global_position.distance_to(pos) <= radius


func prompt() -> String:
	match kind:
		"statue":
			return "[E]  Statue of the Seven — permanent upgrades"
		"gate":
			return "[E]  Domain Gate — begin a descent"
	var info := NpcArt.info(npc_id)
	return "[E]  Talk to %s" % str(info["name"])


func _draw() -> void:
	match kind:
		"statue":
			_draw_statue()
		"gate":
			_draw_gate()
		"npc":
			NpcArt.draw_npc(self, npc_id, _t, facing)
			var info := NpcArt.info(npc_id)
			var font := ThemeDB.fallback_font
			var name_text := str(info["name"])
			draw_string_outline(font, Vector2(-60, -132), name_text, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, 4, Color(0, 0, 0, 0.8))
			draw_string(font, Vector2(-60, -132), name_text, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, info["accent"])


func _draw_statue() -> void:
	var anemo := Element.color_of(Element.Type.ANEMO)
	Art.shadow(self, Vector2(0, 6), 120.0, 0.35)
	var stone := Color(0.78, 0.8, 0.84)
	var dark := Color(0.55, 0.58, 0.64)
	# pedestal
	Art.poly_o(self, PackedVector2Array([Vector2(-110, 0), Vector2(110, 0), Vector2(90, -50), Vector2(-90, -50)]), dark, 3.0)
	Art.poly_o(self, PackedVector2Array([Vector2(-80, -50), Vector2(80, -50), Vector2(70, -90), Vector2(-70, -90)]), stone, 3.0)
	# wings
	for s in [-1.0, 1.0]:
		var w := PackedVector2Array([Vector2(30 * s, -170), Vector2(130 * s, -250), Vector2(150 * s, -200), Vector2(120 * s, -150), Vector2(60 * s, -120)])
		Art.poly_o(self, w, Color(0.88, 0.9, 0.94), 2.5)
	# seated figure
	Art.poly_o(self, PackedVector2Array([Vector2(-46, -90), Vector2(46, -90), Vector2(36, -190), Vector2(-36, -190)]), stone, 3.0)
	Art.ellipse_o(self, Vector2(0, -214), 26.0, 28.0, stone, 3.0)
	Art.poly_o(self, PackedVector2Array([Vector2(-30, -224), Vector2(30, -224), Vector2(12, -260), Vector2(-14, -262)]), dark, 2.0)
	# hands holding the orb of Anemo
	var orb := Vector2(0, -150 + sin(_t * 1.6) * 3.0)
	var pulse := 0.5 + 0.5 * sin(_t * 2.4)
	draw_circle(orb, 34.0 + 10.0 * glow, Color(anemo, 0.12 + 0.18 * glow + 0.08 * pulse))
	draw_circle(orb, 20.0, Color(anemo, 0.55 + 0.35 * glow))
	draw_circle(orb, 9.0, Color(0.9, 1.0, 0.97))


func _draw_gate() -> void:
	var col: Color = Color(1.0, 0.8, 0.4) if golden else Color(0.62, 0.4, 0.95)
	var anemo := Element.color_of(Element.Type.ANEMO)
	Art.shadow(self, Vector2(0, 6), 110.0, 0.35)
	var stone := Color(0.34, 0.33, 0.4)
	for s in [-1.0, 1.0]:
		Art.poly_o(self, PackedVector2Array([Vector2(70 * s, 0), Vector2(100 * s, 0), Vector2(100 * s, -190), Vector2(70 * s, -200)]), stone, 3.0)
	Art.poly_o(self, PackedVector2Array([Vector2(-110, -190), Vector2(110, -190), Vector2(96, -230), Vector2(0, -260), Vector2(-96, -230)]), stone.lightened(0.1), 3.0)
	# swirling portal
	var c := Vector2(0, -98)
	draw_set_transform(c, 0.0, Vector2(1.0, 1.35))
	draw_circle(Vector2.ZERO, 66.0, Color(0.05, 0.02, 0.1, 0.9))
	for i in 3:
		var a := _t * (1.6 + 0.4 * float(i)) + float(i) * 2.1
		draw_arc(Vector2.ZERO, 22.0 + 15.0 * float(i), a, a + 3.6, 24, Color(col, 0.75 - 0.15 * float(i)), 4.0)
	draw_arc(Vector2.ZERO, 64.0, 0.0, TAU, 48, Color(anemo, 0.5), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2(0, -232), 9.0, Color(col, 0.6 + 0.4 * sin(_t * 3.0)))
