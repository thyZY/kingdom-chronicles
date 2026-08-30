class_name PlaceholderUnitVisual
extends RefCounted


const FALLBACK_SYMBOLS: Dictionary = {
	"civilian": "\u5de5",
	"infantry": "\u5175",
	"cavalry": "\u9a91",
	"ranged": "\u5f13",
	"artillery": "\u70ae",
	"mage": "\u6cd5",
	"priest": "\u796d",
	"navy": "\u8230",
	"transport": "\u8fd0",
	"monster": "\u517d",
	"mech": "\u673a",
	"commander": "\u5c06",
	"summon": "\u53ec",
	"siege_cart": "\u8f66",
}


static func symbol_for(unit_data: Dictionary) -> String:
	var configured: String = String(unit_data.get("placeholder_symbol", ""))
	if configured != "":
		return configured
	for category_value: Variant in unit_data.get("categories", []):
		var category: String = String(category_value)
		if FALLBACK_SYMBOLS.has(category):
			return String(FALLBACK_SYMBOLS[category])
	return "?"


static func color_for(faction_group: String) -> Color:
	match faction_group:
		"ally", "kingdom":
			return Color(0.12, 0.35, 0.95)
		"enemy", "clan":
			return Color(0.86, 0.13, 0.12)
		"tribal":
			return Color(0.25, 0.62, 0.25)
		_:
			return Color(0.75, 0.75, 0.75)
