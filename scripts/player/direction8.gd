class_name Direction8
extends RefCounted
## Visual-only 8-direction picker for the sprite renderer (Milestone 6).
## Movement and aiming stay 360°; only the picture snaps to the nearest of
## 8 directions (45° slices). Screen space: angle 0 = east, y points down.
##
## Index: 0 E, 1 SE, 2 S, 3 SW, 4 W, 5 NW, 6 N, 7 NE.
## Only 5 directions are painted (s, se, e, ne, n); SW, W and NW reuse the
## mirrored SE, E and NE strips.

const E := 0
const SE := 1
const S := 2
const SW := 3
const W := 4
const NW := 5
const N := 6
const NE := 7

const NAMES := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const PAINTED := ["s", "se", "e", "ne", "n"]
## Which painted strip each direction uses.
const STRIP := ["e", "se", "s", "se", "e", "ne", "n", "ne"]
const SLICE := PI / 4.0
const HYSTERESIS := deg_to_rad(6.0)


## Nearest direction for `v`, ignoring vectors too short to have a direction.
## Keeps `current` until `v` leaves its slice by more than the hysteresis band,
## so a stick resting on a boundary does not flicker between two pictures.
static func pick(v: Vector2, current: int = -1, hysteresis: float = HYSTERESIS) -> int:
	if v.length_squared() < 0.0001:
		return current if current >= 0 else S
	var a := v.angle()
	if current >= 0 and current < 8:
		var centre := current * SLICE
		if absf(angle_difference(centre, a)) <= SLICE * 0.5 + hysteresis:
			return current
	return wrapi(roundi(a / SLICE), 0, 8)


static func strip_of(dir: int) -> String:
	return STRIP[wrapi(dir, 0, 8)]


static func is_flipped(dir: int) -> bool:
	var d := wrapi(dir, 0, 8)
	return d == SW or d == W or d == NW


static func name_of(dir: int) -> String:
	return NAMES[wrapi(dir, 0, 8)]


## Unit vector at the centre of a direction's slice.
static func vector_of(dir: int) -> Vector2:
	return Vector2.RIGHT.rotated(wrapi(dir, 0, 8) * SLICE)
