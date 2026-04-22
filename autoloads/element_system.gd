extends Node

enum Element { NONE, FIRE, WATER, ICE, LIGHTNING, EARTH }

# [attacker_element][defender_element] = damage multiplier
const DAMAGE_TABLE: Dictionary = {
	Element.FIRE:      { Element.ICE: 2.0,        Element.WATER: 0.5,      Element.EARTH: 1.0,      Element.LIGHTNING: 1.0 },
	Element.WATER:     { Element.FIRE: 2.0,        Element.ICE: 0.5,        Element.EARTH: 1.0,      Element.LIGHTNING: 1.0 },
	Element.ICE:       { Element.WATER: 2.0,       Element.FIRE: 0.5,       Element.EARTH: 1.0,      Element.LIGHTNING: 1.0 },
	Element.LIGHTNING: { Element.WATER: 2.0,       Element.EARTH: 0.5,      Element.FIRE: 1.0,       Element.ICE: 1.0      },
	Element.EARTH:     { Element.LIGHTNING: 2.0,   Element.FIRE: 1.0,       Element.WATER: 1.0,      Element.ICE: 1.0      },
}

func get_multiplier(attacker: Element, defender: Element) -> float:
	if attacker == Element.NONE or defender == Element.NONE:
		return 1.0
	return DAMAGE_TABLE.get(attacker, {}).get(defender, 1.0)
