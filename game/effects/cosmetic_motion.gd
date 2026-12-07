extends RefCounted
## Pure presentation math, shared by gameplay and wardrobe. No physics writes.
## Semi-implicit damped spring, bounded substeps for variable phone frame times.
static func spring(state: Vector2, target: float, delta: float, stiffness: float, damping: float) -> Vector2:
	var dt := clampf(delta,0.0,0.10)
	var count := maxi(1,ceili(dt*120.0))
	var step := dt/float(count)
	for i in count:
		state.y += ((target-state.x)*stiffness-state.y*damping)*step
		state.x += state.y*step
	return state

## Smooth sag has exact endpoints; only the rendered chain follows this curve.
static func chain_point(start: Vector2, finish: Vector2, bend: Vector2, fraction: float) -> Vector2:
	var t := clampf(fraction,0.0,1.0)
	if t<=0.0:
		return start
	if t>=1.0:
		return finish
	return start.lerp(finish,t)+bend*sin(t*PI)

static func chain_bend(start: Vector2, finish: Vector2, motion: Vector2, slack: float, clock: float) -> Vector2:
	var chord := finish-start
	if chord.length_squared()<1.0:
		return Vector2.ZERO
	var normal := chord.normalized().orthogonal()
	var allowance := minf(26.0,chord.length()*0.10)*clampf(slack,0.0,1.0)
	var bias := clampf(Vector2.DOWN.dot(normal)*0.70-motion.dot(normal)/1000.0,-1.0,1.0)
	return normal*allowance*clampf(bias+sin(clock*TAU*1.5)*0.20,-1.0,1.0)

static func wing_target(speed: Vector2, grounded: bool, pale: bool, clock: float) -> float:
	var air := 0.0 if grounded else clampf(-speed.y/650.0,-1.0,1.0)*0.22
	var rhythm := 3.8 if pale else 2.0
	var flutter := (0.12 if pale else 0.065)*sin(clock*rhythm)
	return clampf(0.86+air+flutter-absf(speed.x)*0.00022,0.52,1.14)
