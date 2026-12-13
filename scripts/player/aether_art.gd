class_name AetherArt
extends RefCounted
## Procedural placeholder art for Aether (the Traveler).
## Gameplay code only calls draw_body() / draw_sword() with a parameter
## Dictionary, so these can later be swapped for real sprite sheets without
## touching player.gd logic.
##
## Parameters (all optional): facing (1 / -1), bob, walk (phase), moving
## (0..1), lean (radians), squash, tint (0..1 white flash), alpha, origin,
## scale, scarf_sway.

const SKIN := Color(1.0, 0.87, 0.76)
const HAIR := Color(0.98, 0.84, 0.44)
const HAIR_DARK := Color(0.86, 0.66, 0.28)
const CLOTH := Color(0.27, 0.2, 0.17)
const CLOTH_LIGHT := Color(0.42, 0.31, 0.24)
const GOLD := Color(0.93, 0.75, 0.36)
const SCARF := Color(0.97, 0.95, 0.89)
const BOOT := Color(0.2, 0.15, 0.13)
const EYE := Color(0.96, 0.67, 0.2)
const BLADE := Color(0.86, 0.9, 0.97)


static func c(col: Color, p: Dictionary) -> Color:
	var tint: float = p.get("tint", 0.0)
	var alpha: float = p.get("alpha", 1.0)
	var out := col.lerp(Color.WHITE, clampf(tint, 0.0, 1.0))
	out.a *= alpha
	return out


static func body_transform(p: Dictionary) -> Transform2D:
	var facing: float = p.get("facing", 1.0)
	var sc: float = p.get("scale", 1.0)
	var squash: float = p.get("squash", 1.0)
	return Transform2D(float(p.get("lean", 0.0)) * facing,
		Vector2(facing * sc * (2.0 - squash), sc * squash), 0.0, p.get("origin", Vector2.ZERO))


static func shoulder_grip(p: Dictionary) -> Vector2:
	return body_transform(p) * Vector2(17, -55 - float(p.get("bob", 0.0)))


static func sword_grip(p: Dictionary, direction: Vector2, angle: float, thrust: float) -> Vector2:
	var transform := body_transform(p)
	var bob: float = p.get("bob", 0.0)
	var progress: float = p["sword_progress"]
	var rest := transform * Vector2(10, -28 - bob)
	var shoulder := transform * Vector2(11, -46 - bob)
	if p["anim"] == "sword_charge_hold":
		var ready := shoulder + Vector2.from_angle(angle) * 10.0 + Vector2(0, 3)
		return rest.lerp(ready, smoothstep(0.0, 1.0, progress))
	if p["anim"] == "sword_dash":
		var trail := shoulder - direction * 12.0 + Vector2(0, 10)
		return rest.lerp(trail, 0.32 + 0.68 * sin(PI * progress))
	var lift := smoothstep(0.0, 0.16, progress) * (1.0 - smoothstep(0.66, 1.0, progress))
	var swing := shoulder + Vector2(0, 9) + direction * 7.0 + Vector2.from_angle(angle) * (15.0 + thrust * 0.45)
	return rest.lerp(swing, lift)


## Foot offset for one leg at cycle phase u (0 = contact, forward).
## Returns (x forward, lift up) in body pixels, scaled by how fast we move.
static func leg_foot(u: float, moving: float) -> Vector2:
	const STANCE := 0.4
	const REACH := 8.0
	var x: float
	var lift: float
	if u < STANCE:
		x = REACH - 2.0 * REACH * (u / STANCE)
		lift = 0.0
	else:
		var s := (u - STANCE) / (1.0 - STANCE)
		var fwd := smoothstep(0.0, 1.0, minf(1.0, s * 1.15))
		x = -REACH - 0.5 * REACH * sin(PI * minf(1.0, s * 2.2)) * (1.0 - fwd) + 2.0 * REACH * fwd
		lift = 7.0 * sin(PI * pow(s, 0.8))
	return Vector2(x, lift) * moving


static func _draw_leg(ci: CanvasItem, p: Dictionary, hip: Vector2, foot: Vector2, moving: float, shade: float) -> void:
	var ankle := Vector2(hip.x + foot.x, -2.0 - foot.y)
	var span := ankle - hip
	var length := 25.0
	# knee pushes forward as the leg shortens (two equal segments)
	var half := span.length() * 0.5
	var bend := sqrt(maxf(0.0, (length * 0.5) * (length * 0.5) - half * half))
	var knee := hip + span * 0.5 + Vector2(1, 0) * bend * (0.6 + 0.4 * moving)
	var boot := c(BOOT.darkened(shade), p)
	Art.poly_o(ci, _limb(hip, knee, 4.6, 4.0), boot, 2.0)
	Art.poly_o(ci, _limb(knee, ankle, 4.0, 3.6), boot, 2.0)
	# foot: points forward, toes dip while the foot is lifted behind
	var toe_drop := clampf(foot.y / 9.0, 0.0, 1.0) * clampf(-foot.x / 8.0 + 0.3, 0.0, 1.0) * 4.0
	Art.poly_o(ci, PackedVector2Array([ankle + Vector2(-4.5, -3), ankle + Vector2(3, -3), ankle + Vector2(7, 1.5 + toe_drop),
		ankle + Vector2(-4.5, 2)]), boot.darkened(0.15), 2.0)


static func _limb(a: Vector2, b: Vector2, wa: float, wb: float) -> PackedVector2Array:
	var n := (b - a).normalized().orthogonal()
	if n == Vector2.ZERO:
		n = Vector2.RIGHT
	return PackedVector2Array([a + n * wa, b + n * wb, b - n * wb, a - n * wa])


static func draw_body(ci: CanvasItem, p: Dictionary) -> void:
	var bob: float = p.get("bob", 0.0)
	var walk: float = p.get("walk", 0.0)
	var moving: float = p.get("moving", 0.0)
	var sway: float = p.get("scarf_sway", 0.0) + sin(walk * 0.5) * 3.0 * moving
	var transform := body_transform(p)
	ci.draw_set_transform_matrix(transform)

	var y := -bob

	# Braid (behind the body)
	Art.ellipse_o(ci, Vector2(-11, -55 + y), 5.0, 6.0, c(HAIR_DARK, p), 2.0)
	Art.ellipse_o(ci, Vector2(-14, -46 + y), 4.5, 5.5, c(HAIR_DARK, p), 2.0)
	Art.ellipse_o(ci, Vector2(-16 - sway * 0.3, -38 + y), 4.0, 5.0, c(HAIR, p), 2.0)

	# Scarf tail flowing behind
	Art.poly_o(ci, PackedVector2Array([
		Vector2(-4, -50 + y), Vector2(-24 - sway, -41 + y),
		Vector2(-28 - sway, -32 + y), Vector2(-6, -44 + y)]), c(SCARF, p), 2.0)

	# Legs / boots: run cycle with a planted stance foot, knee bend and a
	# swing that kicks up behind and reaches forward (see leg_foot()).
	var u := fposmod(walk / TAU, 1.0)
	# far leg first, a shade darker so the two read apart
	_draw_leg(ci, p, Vector2(-5, -24 + y), leg_foot(u, moving), moving, 0.25)
	_draw_leg(ci, p, Vector2(5, -24 + y), leg_foot(fposmod(u + 0.5, 1.0), moving), moving, 0.0)

	# Tunic
	Art.poly_o(ci, PackedVector2Array([
		Vector2(-12, -50 + y), Vector2(12, -50 + y),
		Vector2(16, -19 + y), Vector2(-16, -19 + y)]), c(CLOTH, p))
	Art.poly(ci, PackedVector2Array([
		Vector2(2, -48 + y), Vector2(11, -48 + y),
		Vector2(14, -21 + y), Vector2(4, -21 + y)]), c(CLOTH_LIGHT, p))
	ci.draw_rect(Rect2(-14, -31 + y, 28, 4), c(GOLD, p))
	ci.draw_line(Vector2(-16, -20 + y), Vector2(16, -20 + y), c(GOLD, p), 2.0)

	# Scarf around the neck
	Art.ellipse_o(ci, Vector2(0, -50 + y), 13.0, 5.0, c(SCARF, p), 2.0)

	# Head
	Art.ellipse_o(ci, Vector2(2, -63 + y), 12.0, 12.5, c(SKIN, p))

	# Hair cap with bangs
	Art.poly_o(ci, PackedVector2Array([
		Vector2(-12, -62 + y), Vector2(-11, -73 + y), Vector2(-2, -79 + y),
		Vector2(9, -77 + y), Vector2(15, -68 + y), Vector2(14, -62 + y),
		Vector2(8, -67 + y), Vector2(3, -61 + y), Vector2(-2, -66 + y),
		Vector2(-6, -60 + y)]), c(HAIR, p), 2.0)

	# Eye
	ci.draw_rect(Rect2(7, -63 + y, 3, 5), c(EYE, p))
	ci.draw_rect(Rect2(8, -62 + y, 1.5, 3), c(Color(0.2, 0.1, 0.05), p))

	# White flower hair ornament
	Art.ellipse(ci, Vector2(-7, -75 + y), 3.0, 3.0, c(Color(1, 1, 1), p))
	Art.ellipse(ci, Vector2(-3, -76 + y), 2.5, 2.5, c(Color(1, 1, 1), p))
	Art.ellipse(ci, Vector2(-5, -73 + y), 1.5, 1.5, c(GOLD, p))

	if p.has("swing_grip") or p.get("shoulder_carry", false):
		var shoulder := Vector2(11, -46 + y)
		var wrist := Vector2(17, -55 + y)
		var elbow := Vector2(22, -38 + y)
		if p.has("swing_grip"):
			wrist = transform.affine_inverse() * Vector2(p["swing_grip"])
			elbow = shoulder.lerp(wrist, 0.55) + Vector2(1, 7)
		var arm := PackedVector2Array([shoulder, elbow, wrist])
		ci.draw_polyline(arm, c(Art.OUTLINE, p), 9.0, true)
		ci.draw_polyline(arm, c(CLOTH_LIGHT, p), 6.0, true)
		Art.ellipse_o(ci, arm[0], 6.0, 5.0, c(GOLD, p), 1.5)

	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Draws the sword with its grip at `hand`, pointing along `angle`.
static func draw_sword(ci: CanvasItem, hand: Vector2, angle: float, p: Dictionary, glow: Color = Color(0, 0, 0, 0)) -> void:
	var sc: float = p.get("scale", 1.0)
	ci.draw_set_transform(hand, angle, Vector2(sc, sc))
	if glow.a > 0.0:
		ci.draw_line(Vector2(8, 0), Vector2(60, 0), glow, 10.0)
	Art.poly_o(ci, PackedVector2Array([
		Vector2(8, -3), Vector2(52, -2.5), Vector2(63, 0),
		Vector2(52, 2.5), Vector2(8, 3)]), c(BLADE, p), 2.0)
	ci.draw_line(Vector2(10, 0), Vector2(54, 0), c(Color(1, 1, 1), p), 1.0)
	ci.draw_rect(Rect2(5, -8, 4, 16), c(GOLD, p))
	ci.draw_rect(Rect2(-6, -2, 11, 4), c(Color(0.3, 0.22, 0.36), p))
	Art.ellipse(ci, Vector2(-7, 0), 3.0, 3.0, c(GOLD, p))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
