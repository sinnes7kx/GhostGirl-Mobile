extends Room
const STONE := preload("res://props/conjured_moonstone.gd")
var latched := false
var bounced_stone := false
func _ready() -> void:
	super._ready()
	$Mushroom.bounced.connect(_on_bounced)
	$Plate.changed.connect(_on_plate)
func _on_bounced(body: Node2D) -> void:
	if body.get_script()==STONE:
		bounced_stone = true
func _on_plate(pressed: bool) -> void:
	if not pressed or not bounced_stone:
		return
	for body in $Plate.get_overlapping_bodies():
		if body.get_script()==STONE:
			latched = true
			$Gate.set_open(true)
func daily_result() -> void:
	pass
func _on_exit() -> void:
	if latched:
		super._on_exit()
