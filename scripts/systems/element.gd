class_name Element
extends RefCounted
## The seven Teyvat elements plus NONE (physical). Colours and helpers used
## by combat, reactions, UI and effects.

enum Type { NONE, PYRO, HYDRO, ELECTRO, CRYO, ANEMO, GEO, DENDRO }


static func color_of(e: int) -> Color:
	match e:
		Type.PYRO:
			return Color(1.0, 0.47, 0.25)
		Type.HYDRO:
			return Color(0.3, 0.68, 1.0)
		Type.ELECTRO:
			return Color(0.78, 0.5, 1.0)
		Type.CRYO:
			return Color(0.62, 0.92, 1.0)
		Type.ANEMO:
			return Color(0.45, 1.0, 0.8)
		Type.GEO:
			return Color(1.0, 0.8, 0.32)
		Type.DENDRO:
			return Color(0.62, 0.9, 0.28)
	return Color(0.96, 0.96, 0.96)


static func name_of(e: int) -> String:
	match e:
		Type.PYRO:
			return "Pyro"
		Type.HYDRO:
			return "Hydro"
		Type.ELECTRO:
			return "Electro"
		Type.CRYO:
			return "Cryo"
		Type.ANEMO:
			return "Anemo"
		Type.GEO:
			return "Geo"
		Type.DENDRO:
			return "Dendro"
	return "Physical"


## Elements that Anemo can Swirl (and Geo can Crystallize).
static func can_be_swirled(e: int) -> bool:
	return e == Type.PYRO or e == Type.HYDRO or e == Type.ELECTRO or e == Type.CRYO


## "pyro" -> Type.PYRO (case-insensitive); NONE if unknown.
static func from_name(n: String) -> int:
	match n.to_lower():
		"pyro":
			return Type.PYRO
		"hydro":
			return Type.HYDRO
		"electro":
			return Type.ELECTRO
		"cryo":
			return Type.CRYO
		"anemo":
			return Type.ANEMO
		"geo":
			return Type.GEO
		"dendro":
			return Type.DENDRO
	return Type.NONE
