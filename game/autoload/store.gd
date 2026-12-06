extends Node
## Cosmetic store interface. Sells specific items for real money; never rolls (GAME_DESIGN.md §6b).
##
## Backends plug in behind this interface: Google Play Billing (Android plugin
## "GodotGooglePlayBilling") and StoreKit (iOS "InAppStore"). Neither is wired in the prototype,
## so the store honestly reports that it is unavailable, and the UI must not show buy buttons.

signal purchased(sku: String)
signal purchase_failed(sku: String, reason: String)
signal restored(skus: PackedStringArray)

var _unavailable_reason := ""


func _ready() -> void:
	if OS.has_feature("android") and Engine.has_singleton("GodotGooglePlayBilling"):
		_unavailable_reason = "Google Play Billing plugin found but not connected yet."
	elif OS.has_feature("ios") and Engine.has_singleton("InAppStore"):
		_unavailable_reason = "StoreKit plugin found but not connected yet."
	else:
		_unavailable_reason = "Store not available on this device."


func is_available() -> bool:
	return false


func unavailable_reason() -> String:
	return _unavailable_reason


## Products the store would list: catalog items that have a platform SKU.
func products() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in Cosmetics.CATALOG:
		if entry.sku != "":
			out.append(entry)
	return out


func purchase(sku: String) -> void:
	purchase_failed.emit(sku, _unavailable_reason)


func restore() -> void:
	restored.emit(PackedStringArray())
