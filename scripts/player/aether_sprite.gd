class_name AetherSprite
extends RefCounted
## Sprite renderer for Aether (Milestone 6 engine preparation).
##
## Same entry point as the procedural AetherArt: draw_body(ci, p) with the
## player's art params. It is OFF by default; the procedural Aether stays the
## default renderer and the automatic fallback.
##
## Debug switch (F7 in debug builds) cycles:
##   OFF     - procedural Aether (default, exactly as before)
##   SPRITES - production strips from res://assets/characters/aether/sheets/
##             (anything missing falls back to the procedural Aether)
##   TEST    - in-memory TEST frames (magenta blocks, never saved to disk),
##             only for checking layering, mirroring and weapon attachment.
##
## Strip format (see the Production Plan v2 doc):
##   aether_<anim>_<dir>.png   frames left to right, 256x256 each
##   aether_<anim>_<dir>.json  {fps, loop, frame_size, anchor, frames:[{hand,
##                              grip_angle, weapon_behind, impact}]}
##   <dir> is one of the 5 painted directions: s, se, e, ne, n.

enum Mode { OFF, SPRITES, TEST }

const SHEETS_DIR := "res://assets/characters/aether/sheets/"
## 3D toon renders of the rigged v4 model (Idle + Run so far). F8 swaps them in
## while SPRITES mode is on; any animation they do not cover keeps the painted strip.
const SHEETS_3D_DIR := "res://assets/characters/aether/sheets_3d/"
const FRAME := 256
const ANCHOR := Vector2(128, 236)
## Painted at 2x display size: a 220 px figure shows about 110 world px tall.
const SCALE := 0.5
const ANIMS := [
	"idle", "run", "run_shoulder", "dash", "hurt", "death", "charge_hold", "charge_release",
	"sword_charge_hold", "sword_dash",
	"skill", "skill_geo", "burst", "slash_a", "slash_b", "thrust", "overhead",
	"spin", "flurry", "bow_draw", "bow_release", "cast_one", "cast_two",
]
const MODE_NAMES := ["OFF", "SPRITES", "TEST"]

static var mode: int = Mode.OFF
static var _files := {}  # anim -> strip -> entry
static var _files_loaded := false
static var _test := {}
static var _registered := {}  # strips injected by code (QA tests)
static var use_3d := false


# --------------------------------------------------------------------------
# Switch
# --------------------------------------------------------------------------
static func active() -> bool:
	return mode != Mode.OFF


static func set_mode(m: int) -> void:
	mode = clampi(m, Mode.OFF, Mode.TEST)
	if mode == Mode.SPRITES and not _files_loaded:
		reload_files()
	elif mode == Mode.TEST and _test.is_empty():
		_test = build_test_set()


static func cycle_mode() -> int:
	set_mode((mode + 1) % 3)
	print("[AetherSprite] render mode: %s (%d strips available)" % [MODE_NAMES[mode], strip_count()])
	return mode


static func mode_name() -> String:
	return MODE_NAMES[mode]


## F8 (debug): swap the 3D-rendered Idle/Run strips in or out.
static func toggle_3d() -> bool:
	use_3d = not use_3d
	if _files_loaded:
		reload_files()
	print("[AetherSprite] 3D strips: %s" % ("ON" if use_3d else "OFF"))
	return use_3d


## Short label shown above Aether while a non-default mode is on.
static func status_label() -> String:
	match mode:
		Mode.TEST:
			return "SPRITE TEST"
		Mode.SPRITES:
			if strip_count() == 0:
				return "SPRITES: none (fallback)"
			return "SPRITES 3D" if use_3d else "SPRITES"
	return ""


# --------------------------------------------------------------------------
# Loading
# --------------------------------------------------------------------------
static func reload_files() -> void:
	_files = {}
	_files_loaded = true
	for anim in ANIMS:
		for strip in Direction8.PAINTED:
			var base: String = SHEETS_DIR + "aether_%s_%s" % [anim, strip]
			var base_3d: String = SHEETS_3D_DIR + "aether_%s_%s" % [anim, strip]
			if use_3d and ResourceLoader.exists(base_3d + ".png"):
				base = base_3d
			if not ResourceLoader.exists(base + ".png"):
				continue
			var tex := load(base + ".png") as Texture2D
			if tex == null:
				continue
			var meta := {}
			if FileAccess.file_exists(base + ".json"):
				var parsed = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
				if parsed is Dictionary:
					meta = parsed
				else:
					push_warning("AetherSprite: bad JSON in %s.json" % base)
			var entry := make_entry(tex, meta)
			if entry.is_empty():
				push_warning("AetherSprite: %s.png rejected (frame size mismatch)" % base)
				continue
			entry["src"] = base
			for layer in ["upper", "legs"]:
				var layer_path := base + "_" + str(layer) + ".png"
				if ResourceLoader.exists(layer_path):
					entry[layer] = load(layer_path)
			if not _files.has(anim):
				_files[anim] = {}
			_files[anim][strip] = entry


## Builds a strip entry from a texture and its JSON metadata.
## Returns {} when the texture does not divide into whole frames.
static func make_entry(tex: Texture2D, meta: Dictionary) -> Dictionary:
	if tex == null:
		return {}
	var fs: Array = meta.get("frame_size", [FRAME, FRAME])
	var fw := int(fs[0]) if fs.size() > 0 else FRAME
	var fh := int(fs[1]) if fs.size() > 1 else FRAME
	if fw <= 0 or fh <= 0 or tex.get_height() != fh or tex.get_width() % fw != 0:
		return {}
	var n := int(float(tex.get_width()) / float(fw))
	var an: Array = meta.get("anchor", [ANCHOR.x, ANCHOR.y])
	var frames: Array = []
	var raw: Array = meta.get("frames", [])
	for i in n:
		var f := {"hand": null, "grip": NAN, "behind": false, "impact": false}
		if i < raw.size() and raw[i] is Dictionary:
			var d: Dictionary = raw[i]
			if d.get("hand") is Array and d["hand"].size() >= 2:
				f["hand"] = Vector2(float(d["hand"][0]), float(d["hand"][1]))
			if d.has("grip_angle"):
				f["grip"] = deg_to_rad(float(d["grip_angle"]))
			f["behind"] = bool(d.get("weapon_behind", false))
			f["impact"] = bool(d.get("impact", false))
		frames.append(f)
	return {
		"tex": tex,
		"n": n,
		"fps": maxf(float(meta.get("fps", 8.0)), 0.1),
		"loop": bool(meta.get("loop", true)),
		"fw": fw,
		"fh": fh,
		"anchor": Vector2(float(an[0]), float(an[1])),
		"frames": frames,
	}


## Lets code (QA tests) inject a strip without files.
static func register(anim: String, strip: String, tex: Texture2D, meta: Dictionary) -> bool:
	var entry := make_entry(tex, meta)
	if entry.is_empty():
		return false
	if not _registered.has(anim):
		_registered[anim] = {}
	_registered[anim][strip] = entry
	return true


static func clear_registered() -> void:
	_registered = {}


static func _active_set() -> Dictionary:
	match mode:
		Mode.SPRITES:
			if not _registered.is_empty():
				return _registered
			return _files
		Mode.TEST:
			return _test
	return {}


static func strip_count() -> int:
	var c := 0
	var s := _active_set()
	for a in s:
		c += s[a].size()
	return c


static func has_anim(anim: String, strip: String) -> bool:
	var s := _active_set()
	return s.has(anim) and s[anim].has(strip)


# --------------------------------------------------------------------------
# Frame lookup
# --------------------------------------------------------------------------
static func frame_index(entry: Dictionary, t: float) -> int:
	var n: int = entry["n"]
	var i := int(floor(maxf(t, 0.0) * float(entry["fps"])))
	if entry["loop"]:
		return i % n
	return mini(i, n - 1)


## Which strip and frame the params ask for. `exact` is false when the
## requested animation is missing and "idle" is shown instead.
## Returns {} when nothing can be drawn (caller uses the procedural Aether).
static func resolve(p: Dictionary) -> Dictionary:
	if not active():
		return {}
	var dir: int = p.get("dir8", Direction8.S)
	var strip := Direction8.strip_of(dir)
	var anim: String = p.get("anim", "idle")
	var exact := true
	if not has_anim(anim, strip):
		anim = "idle"
		exact = false
		if not has_anim(anim, strip):
			return {}
	var entry: Dictionary = _active_set()[anim][strip]
	var frame := frame_index(entry, p.get("anim_t", 0.0))
	if exact and p.has("sword_progress") and not entry["loop"]:
		frame = roundi(float(entry["n"] - 1) * clampf(float(p["sword_progress"]), 0.0, 1.0))
	return {
		"entry": entry,
		"anim": anim,
		"idx": frame,
		"flip": Direction8.is_flipped(dir),
		"exact": exact,
	}


## Same transform the body is drawn with (feet at the node origin).
static func body_transform(p: Dictionary, r: Dictionary) -> Transform2D:
	var sc: float = p.get("scale", 1.0)
	var sq := clampf(1.0 + (float(p.get("squash", 1.0)) - 1.0) * 0.5, 0.88, 1.12)
	var lean: float = p.get("lean", 0.0) * (0.5 if r["exact"] else 1.0)
	var fx := -1.0 if r["flip"] else 1.0
	var facing: float = p.get("facing", 1.0)
	return Transform2D(lean * facing, Vector2(fx * SCALE * sc * (2.0 - sq), SCALE * sc * sq), 0.0, Vector2.ZERO)


## Adjust the upper body toward the blended glove while keeping y = 0 anchored.
static func grip_aligned_transform(xf: Transform2D, hand: Vector2, offset: Vector2) -> Transform2D:
	if absf(hand.y) < 12.0:
		return xf
	var shear := offset / hand.y
	return Transform2D(xf.x + shear * xf.x.y, xf.y + shear * xf.y.y, xf.origin + shear * xf.origin.y)


## Draws Aether's body. Returns false if no sprite is available, so the caller
## can draw the procedural Aether instead.
static func draw_body(ci: CanvasItem, p: Dictionary, offset := Vector2.ZERO, opacity := 1.0) -> bool:
	var r := resolve(p)
	if r.is_empty():
		return false
	var e: Dictionary = r["entry"]
	var xf := body_transform(p, r)
	var painted_hand = e["frames"][r["idx"]]["hand"]
	if offset != Vector2.ZERO and painted_hand is Vector2:
		xf = grip_aligned_transform(xf, xf * (painted_hand - e["anchor"]), offset)
	ci.draw_set_transform_matrix(xf)
	var anchor: Vector2 = e["anchor"]
	var size := Vector2(e["fw"], e["fh"])
	var src := Rect2(Vector2(r["idx"] * e["fw"], 0), size)
	var color := Color(1, 1, 1, opacity * float(p.get("alpha", 1.0)))
	var body_texture: Texture2D = e["tex"]
	if e.has("upper") and p.has("gait_time") and float(p.get("moving", 0.0)) > 0.02:
		var leg_dir: int = p["gait_direction"]
		var legs: Dictionary = _active_set().get("run", {}).get(Direction8.strip_of(leg_dir), {})
		if legs.has("legs"):
			var leg_xf := xf
			if Direction8.is_flipped(leg_dir) != bool(r["flip"]):
				leg_xf.x = -leg_xf.x
			# Align painted hip centers when travelling across the attack direction.
			var hips := {"e": -3.0, "se": 9.0, "s": -1.0, "ne": -17.0, "n": -1.0}
			leg_xf.origin += xf.x * float(hips[Direction8.strip_of(p["dir8"])]) - leg_xf.x * float(hips[Direction8.strip_of(leg_dir)])
			ci.draw_set_transform_matrix(leg_xf)
			var step := frame_index(legs, p["gait_time"])
			ci.draw_texture_rect_region(legs["legs"], Rect2(-anchor, size), Rect2(Vector2(step * size.x, 0), size), color)
			ci.draw_set_transform_matrix(xf)
			body_texture = e["upper"]
	ci.draw_texture_rect_region(body_texture, Rect2(-anchor, size), src, color)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


## Hand position in the player's local space from the frame's JSON, or null
## when the current frame has no hand data (or "idle" is only a fallback).
static func hand_local(p: Dictionary):
	var r := resolve(p)
	if r.is_empty() or not r["exact"]:
		return null
	var e: Dictionary = r["entry"]
	var f: Dictionary = e["frames"][r["idx"]]
	if f["hand"] == null:
		return null
	return body_transform(p, r) * (f["hand"] - e["anchor"])


static func weapon_behind(p: Dictionary) -> bool:
	var r := resolve(p)
	if r.is_empty() or not r["exact"]:
		return false
	return r["entry"]["frames"][r["idx"]]["behind"]


## Painted grip angle (radians, mirrored when flipped), or NAN if not given.
static func grip_angle(p: Dictionary) -> float:
	var r := resolve(p)
	if r.is_empty() or not r["exact"]:
		return NAN
	var g: float = r["entry"]["frames"][r["idx"]]["grip"]
	if is_nan(g):
		return NAN
	return PI - g if r["flip"] else g


# --------------------------------------------------------------------------
# TEST frames (in memory only; clearly not production art)
# --------------------------------------------------------------------------
const TEST_HANDS := {
	"s": Vector2(100, 168), "se": Vector2(150, 170), "e": Vector2(152, 166),
	"ne": Vector2(150, 158), "n": Vector2(156, 160),
}


static func build_test_set() -> Dictionary:
	var out := {}
	for anim in ["idle", "run"]:
		out[anim] = {}
		for strip in Direction8.PAINTED:
			var meta := {
				"anim": anim, "dir": strip, "fps": 8 if anim == "idle" else 12,
				"loop": true, "frame_size": [FRAME, FRAME],
				"anchor": [ANCHOR.x, ANCHOR.y], "frames": [],
			}
			var img := Image.create(FRAME * 8, FRAME, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			for f in 8:
				var hand := _paint_test_frame(img, f * FRAME, anim, strip, f)
				meta["frames"].append({
					"hand": [hand.x, hand.y], "grip_angle": 100,
					"weapon_behind": strip == "n" or strip == "ne", "impact": false,
				})
			img.generate_mipmaps()
			var entry := make_entry(ImageTexture.create_from_image(img), meta)
			out[anim][strip] = entry
	return out


static func _paint_test_frame(img: Image, ox: int, anim: String, strip: String, f: int) -> Vector2:
	var ph := float(f) / 8.0 * TAU
	var lift := int(round(absf(sin(ph)) * 4.0)) if anim == "run" else int(round(sin(ph) * 1.5))
	var stride := int(round(sin(ph) * 10.0)) if anim == "run" else 0
	var side := strip == "e" or strip == "se" or strip == "ne"
	var ink := Color(0.12, 0.04, 0.1)
	var body := Color(1.0, 0.0, 0.8)
	var stripe := Color(0.75, 0.0, 0.6)
	# Legs (feet end exactly on y = 236, the anchor line)
	var l1 := Rect2i(ox + 110 + (stride if side else 0), 192 - lift, 14, 44 + lift - (maxi(stride, 0) if not side else 0))
	var l2 := Rect2i(ox + 132 - (stride if side else 0), 192 - lift, 14, 44 + lift - (maxi(-stride, 0) if not side else 0))
	for r in [l1, l2]:
		img.fill_rect(r.grow(2), ink)
		img.fill_rect(r, body)
	# Torso with stripes so it can never be mistaken for real art
	var torso := Rect2i(ox + 104, 130 - lift, 48, 66)
	img.fill_rect(torso.grow(2), ink)
	img.fill_rect(torso, body)
	for y in range(torso.position.y, torso.end.y, 8):
		img.fill_rect(Rect2i(torso.position.x, y, torso.size.x, 3), stripe)
	# Head
	var head := Rect2i(ox + 108, 84 - lift, 40, 42)
	img.fill_rect(head.grow(2), ink)
	img.fill_rect(head, Color(1.0, 0.86, 0.95))
	# Direction markers: eyes for the visible face, gold braid when seen from behind
	match strip:
		"s":
			img.fill_rect(Rect2i(ox + 116, 100 - lift, 6, 8), ink)
			img.fill_rect(Rect2i(ox + 134, 100 - lift, 6, 8), ink)
		"se":
			img.fill_rect(Rect2i(ox + 124, 100 - lift, 6, 8), ink)
			img.fill_rect(Rect2i(ox + 140, 100 - lift, 6, 8), ink)
		"e":
			img.fill_rect(Rect2i(ox + 140, 100 - lift, 6, 8), ink)
		"ne":
			img.fill_rect(Rect2i(ox + 144, 96 - lift, 4, 6), ink)
			img.fill_rect(Rect2i(ox + 112, 120 - lift, 8, 60), Color(0.98, 0.84, 0.44))
		"n":
			img.fill_rect(Rect2i(ox + 124, 118 - lift, 8, 70), Color(0.98, 0.84, 0.44))
	# Hand marker (yellow): the weapon grip must sit exactly on it
	var hand: Vector2 = TEST_HANDS[strip] + Vector2(0, -lift)
	img.fill_rect(Rect2i(ox + int(hand.x) - 5, int(hand.y) - 5, 10, 10), ink)
	img.fill_rect(Rect2i(ox + int(hand.x) - 4, int(hand.y) - 4, 8, 8), Color(1, 0.95, 0.1))
	return hand
