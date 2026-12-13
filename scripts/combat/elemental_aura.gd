class_name ElementalAura
extends RefCounted
## Tracks which element is currently applied to a unit (its "aura") and
## resolves elemental reactions when a new element hits it.
##
## apply() returns an empty Dictionary when nothing happens, or
## {"reaction": "Swirl", "element": <aura element>, "trigger": <incoming>}.

const AURA_SECONDS := 6.0

var element: int = Element.Type.NONE
var gauge := 0.0  # seconds of aura remaining
var permanent := false  # e.g. an Abyss Mage's innate Pyro


func update(delta: float) -> void:
	if permanent or element == Element.Type.NONE:
		return
	gauge -= delta
	if gauge <= 0.0:
		clear()


func clear() -> void:
	element = Element.Type.NONE
	gauge = 0.0


func apply(incoming: int, amount: float) -> Dictionary:
	if incoming == Element.Type.NONE:
		return {}
	# Anemo and Geo never stay on a target; they react with what is there.
	if incoming == Element.Type.ANEMO or incoming == Element.Type.GEO:
		if Element.can_be_swirled(element):
			var aura_element := element
			_consume(amount * 0.5)
			var r: String = "Swirl" if incoming == Element.Type.ANEMO else "Crystallize"
			return {"reaction": r, "element": aura_element, "trigger": incoming}
		return {}
	if element == Element.Type.NONE or element == incoming:
		element = incoming
		gauge = maxf(gauge, AURA_SECONDS * amount)
		return {}
	var reaction := _resolve(element, incoming)
	if reaction == "":
		element = incoming
		gauge = AURA_SECONDS * amount
		return {}
	var previous := element
	_consume(amount)
	return {"reaction": reaction, "element": previous, "trigger": incoming}


func _consume(amount: float) -> void:
	if permanent:
		return
	gauge -= AURA_SECONDS * amount * 0.6
	if gauge <= 0.0:
		clear()


static func _resolve(a: int, b: int) -> String:
	var p := Element.Type.PYRO
	var h := Element.Type.HYDRO
	var e := Element.Type.ELECTRO
	var c := Element.Type.CRYO
	var d := Element.Type.DENDRO
	if _pair(a, b, p, h):
		return "Vaporize"
	if _pair(a, b, p, c):
		return "Melt"
	if _pair(a, b, p, e):
		return "Overloaded"
	if _pair(a, b, c, e):
		return "Superconduct"
	if _pair(a, b, h, e):
		return "Electro-Charged"
	if _pair(a, b, h, c):
		return "Frozen"
	if _pair(a, b, d, p):
		return "Burning"
	if _pair(a, b, d, h):
		return "Bloom"
	return ""


static func _pair(a: int, b: int, x: int, y: int) -> bool:
	return (a == x and b == y) or (a == y and b == x)
