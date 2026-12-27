class_name Chandelier
extends HookRing
## A candle wheel on a chain. The Rose Hook catches the ring below it, exactly
## like a plain ring. Position is that ring; the chain rises by `chain_length`.
const KIT_PAINT := preload("res://kit/kit_paint.gd")

func _ready() -> void:
	super()
	set_process(true)

func _process(delta: float) -> void:
	super(delta)
	set_process(true)  # the candles never stop flickering

func _draw() -> void:
	var light := smoothstep(0.0, 1.0, _selection_light)
	if light > 0.0:
		LIGHT.halo(self, Vector2.ZERO, Vector2(120, 120), Color("e4bddd"), light * 0.6)
	# Struck, it rocks about the point where the chain takes hold.
	var pivot := Transform2D(0.0, Vector2(0, -132))
	draw_set_transform_matrix(pivot * Transform2D(_swing.x * 0.35, Vector2.ZERO) * pivot.affine_inverse())
	KIT_PAINT.chandelier(self, _t, light)
	draw_set_transform_matrix(Transform2D.IDENTITY)
