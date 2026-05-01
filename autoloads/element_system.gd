extends Node

enum Element { FIRE, WATER, LIGHTNING, EARTH }

# [attacker_element][defender_element] = damage multiplier
const DAMAGE_TABLE: Dictionary = {
	Element.WATER:     { Element.FIRE: 2.0,       Element.LIGHTNING: 0.5 },
	Element.FIRE:      { Element.EARTH: 2.0,      Element.WATER: 0.5     },
	Element.EARTH:     { Element.LIGHTNING: 2.0,  Element.FIRE: 0.5      },
	Element.LIGHTNING: { Element.WATER: 2.0,      Element.EARTH: 0.5     },
}

const ELEMENT_COLORS: Dictionary = {
	Element.FIRE: Color(1.0, 0.3, 0.05),
	Element.WATER: Color(0.15, 0.5, 1.0),
	Element.LIGHTNING: Color(1.0, 0.95, 0.1),
	Element.EARTH: Color(0.45, 0.65, 0.15),
}

func get_multiplier(attacker: Element, defender: Element) -> float:
	return DAMAGE_TABLE.get(attacker, {}).get(defender, 1.0)

func get_color(element: Element) -> Color:
	return ELEMENT_COLORS.get(element, Color.WHITE)
