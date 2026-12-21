class_name Car
extends CharacterBody3D
## Arcade car. A driver node sets throttle, brake and steer; this turns them into movement.
## Same inputs, same result: nothing here is random.

## The car touched a wall. strength is 0 to 1.
signal hit_wall(strength: float)
## The car touched another car. strength is 0 to 1.
signal hit_car(strength: float)
## The car drove onto a different surface.
signal surface_changed(surface: SurfaceDef)
signal slide_changed(sliding: bool)
signal boost_changed(boosting: bool)

## Which car this is. Setting it swaps the model.
@export var def: CarDef:
	set(value):
		def = value
		if is_node_ready():
			_show_model()
## Surface used when the ground has none set.
@export var default_surface: SurfaceDef

@export_group("Feel")
## Downward pull while airborne.
@export_range(1.0, 100.0, 0.5, "suffix:m/s²") var gravity: float = 32.0
## Speed needed before braking in a turn becomes a slide.
@export_range(0.0, 40.0, 0.5, "suffix:m/s") var slide_min_speed: float = 12.0
## How far the stick must be turned for a slide.
@export_range(0.0, 1.0, 0.05) var slide_min_steer: float = 0.25
## Impact speed that counts as a full-strength wall hit.
@export_range(1.0, 60.0, 0.5, "suffix:m/s") var full_hit_speed: float = 24.0
## Keeps the car's speed in real time during a hit pause. On for the player only.
@export var ignore_hit_pause: bool = false

## Set by the driver each tick: 0 to 1, 0 to 1, and -1 (left) to 1 (right).
var throttle: float = 0.0
var brake: float = 0.0
var steer: float = 0.0

## Forward speed in m/s, negative in reverse.
var forward_speed: float = 0.0
## Sideways speed in m/s, positive to the right.
var side_speed: float = 0.0
var surface: SurfaceDef
## The model on show. It comes from the CarDef.
var visual: CarVisual
var sliding: bool = false
var boosting: bool = false:
	set(value):
		if boosting != value:
			boosting = value
			boost_changed.emit(value)

var _wheel: float = 0.0
var _fall_speed: float = 0.0

@onready var _ground_ray: RayCast3D = %GroundRay


func _ready() -> void:
	surface = default_surface
	_show_model()


func _show_model() -> void:
	if visual != null:
		visual.queue_free()
	visual = def.model.instantiate() as CarVisual
	visual.car = self
	add_child(visual)


## How far the front wheels are turned right now, -1 to 1.
func wheel() -> float:
	return _wheel


## Speed as a share of the car's normal top speed.
func speed_ratio() -> float:
	return absf(forward_speed) / def.top_speed


## Puts the car somewhere at a standstill.
func place(at: Transform3D) -> void:
	global_transform = at
	velocity = Vector3.ZERO
	forward_speed = 0.0
	side_speed = 0.0
	_fall_speed = 0.0
	_wheel = 0.0
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var speed_up: float = 1.0 / Engine.time_scale if ignore_hit_pause else 1.0
	delta *= speed_up
	_read_ground()
	_update_steering(delta)
	_update_speed(delta)
	_move(delta, speed_up)


func _read_ground() -> void:
	var body: SurfaceBody = _ground_ray.get_collider() as SurfaceBody
	var now: SurfaceDef = body.surface if body != null and body.surface != null else default_surface
	if is_on_floor() and now != surface:
		surface = now
		surface_changed.emit(now)


## A surface value with part of its penalty removed by the car's rough-ground strength.
func _on_surface(value: float) -> float:
	return lerpf(value, 1.0, def.rough_strength) if surface.is_rough else value


func _update_steering(delta: float) -> void:
	var rate: float = def.steer_return if absf(steer) < absf(_wheel) else def.steer_speed
	_wheel = move_toward(_wheel, clampf(steer, -1.0, 1.0), rate * delta)

	var slide_now: bool = brake > 0.1 and forward_speed > slide_min_speed \
			and absf(_wheel) > slide_min_steer and is_on_floor()
	if slide_now != sliding:
		sliding = slide_now
		slide_changed.emit(sliding)

	var most: float = def.turn_limit(absf(forward_speed))
	if sliding:
		most = minf(most * def.slide_turn, absf(forward_speed) / def.min_radius)
	var turn: float = _wheel * most * signf(forward_speed) * delta
	if not is_on_floor():
		return
	rotate_y(-turn)

	# The car turned under its own momentum: some forward speed is now sideways speed.
	var old_forward: float = forward_speed
	forward_speed = old_forward * cos(turn) + side_speed * sin(turn)
	side_speed = side_speed * cos(turn) - old_forward * sin(turn)

	# Tires pull the sideways speed back to zero. Part of the lost speed goes back into the car.
	var before: float = Vector2(forward_speed, side_speed).length()
	var hold: float = (def.slide_grip if sliding else def.grip) * _on_surface(surface.grip)
	side_speed *= exp(-hold * delta)
	var lost: float = before - Vector2(forward_speed, side_speed).length()
	forward_speed += lost * def.corner_speed_kept * signf(forward_speed)


func _update_speed(delta: float) -> void:
	var top: float = def.top_speed * _on_surface(surface.top_speed)
	var push: float = def.acceleration * _on_surface(surface.acceleration)
	push *= def.acceleration_curve.sample_baked(clampf(forward_speed / def.top_speed, 0.0, 1.0))
	if boosting:
		top *= def.boost_speed
		push += def.boost_push

	if brake > 0.0:
		if forward_speed > 0.0:
			var force: float = def.braking * (def.slide_braking if sliding else 1.0)
			forward_speed = maxf(forward_speed - force * brake * delta, 0.0)
		elif throttle <= 0.0:
			forward_speed = maxf(forward_speed - def.acceleration * brake * delta, -def.reverse_speed)
	if throttle > 0.0 and forward_speed < top * throttle:
		forward_speed = minf(forward_speed + push * throttle * delta, top * throttle)
	elif throttle <= 0.0 and brake <= 0.0:
		forward_speed = move_toward(forward_speed, 0.0, def.coasting * delta)

	# Above the limit, such as driving onto mud or a boost ending: ease down, never snap.
	if forward_speed > top:
		forward_speed = lerpf(top, forward_speed, exp(-surface.drag * delta))


func _move(delta: float, speed_up: float) -> void:
	_fall_speed = 0.0 if is_on_floor() else _fall_speed - gravity * delta
	var ahead: Vector3 = -global_basis.z
	var right: Vector3 = global_basis.x
	var flat: Vector3 = ahead * forward_speed + right * side_speed
	velocity = (flat + Vector3.UP * _fall_speed) * speed_up
	move_and_slide()
	velocity /= speed_up

	for i: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(i)
		var normal: Vector3 = hit.get_normal()
		if absf(normal.y) > 0.5:
			continue
		var other: Car = hit.get_collider() as Car
		if other != null:
			flat = _bump(other, flat, normal)
			forward_speed = flat.dot(ahead)
			side_speed = flat.dot(right)
			continue
		var into: float = -flat.dot(normal)
		if into > 0.5:
			flat += normal * into
			forward_speed = flat.dot(ahead)
			side_speed = flat.dot(right)
			hit_wall.emit(clampf(into / full_hit_speed, 0.0, 1.0))


## Two cars share the push between them, so a touch costs both a little and neither a lot.
func _bump(other: Car, flat: Vector3, normal: Vector3) -> Vector3:
	var theirs: Vector3 = -other.global_basis.z * other.forward_speed + other.global_basis.x * other.side_speed
	var into: float = (theirs - flat).dot(normal)
	if into <= 0.0:
		return flat
	var share: Vector3 = normal * into * 0.5
	other.push(-share)
	hit_car.emit(clampf(into / full_hit_speed, 0.0, 1.0))
	return flat + share


## Adds a sudden change of speed, in m/s.
func push(change: Vector3) -> void:
	forward_speed += change.dot(-global_basis.z)
	side_speed += change.dot(global_basis.x)
