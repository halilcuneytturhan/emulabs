class_name SpearShot
extends Node3D
## Fırlatılan yün mızrak. Basit balistik uçuş; dövüşçünün gövdesine
## yaklaşınca isabet sayılır, zemine/bloğa çarpınca saplanıp kalır.

signal hit(shooter: Fighter, victim: Fighter, point: Vector3, dir: Vector3)

const GRAVITY := 9.0

var style := "spear" ## spear | pom
var gravity := GRAVITY
const HIT_RADIUS := 0.95

var shooter: Fighter
var targets: Array = []
var velocity := Vector3.ZERO
var _life := 4.0
var _stuck := false
var _trail: CPUParticles3D


func setup(p_shooter: Fighter, origin: Vector3, vel: Vector3, p_targets: Array) -> SpearShot:
	shooter = p_shooter
	velocity = vel
	targets = p_targets
	position = origin
	return self


func _ready() -> void:
	if style == "pom":
		Plush.add_mesh(self, Plush.sphere(0.26), Plush.wool(shooter.look.color.lightened(0.15), 24.0, 0.6))
		_trail = CPUParticles3D.new()
		_trail.emitting = false
		add_child(_trail)
		return
	var wood := Plush.flat(Color(0.82, 0.6, 0.32), 0.7)
	Plush.add_mesh(self, Plush.cylinder(0.05, 2.3), wood, Vector3(0, 0, 0.6), Vector3(PI / 2, 0, 0))
	var wrap := Plush.wool(shooter.look.color, 30.0)
	for z in [0.0, 0.9, 1.5]:
		Plush.add_mesh(self, Plush.cylinder(0.07, 0.12), wrap, Vector3(0, 0, z), Vector3(PI / 2, 0, 0))
	Plush.add_mesh(self, Plush.cone(0.13, 0.42), Plush.flat(Color(0.75, 0.78, 0.84), 0.35),
		Vector3(0, 0, -0.68), Vector3(-PI / 2, 0, 0))
	# Arkasından uçuşan yün tüyleri
	_trail = CPUParticles3D.new()
	_trail.amount = 28
	_trail.lifetime = 0.45
	_trail.local_coords = false
	_trail.gravity = Vector3(0, -1.5, 0)
	_trail.initial_velocity_min = 0.2
	_trail.initial_velocity_max = 0.8
	_trail.spread = 180
	_trail.scale_amount_min = 0.6
	_trail.scale_amount_max = 1.2
	var m := SphereMesh.new()
	m.radius = 0.07
	m.height = 0.14
	m.radial_segments = 6
	m.rings = 3
	_trail.mesh = m
	var tm := StandardMaterial3D.new()
	tm.albedo_color = shooter.look.color.lightened(0.35)
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail.material_override = tm
	_trail.position = Vector3(0, 0, 1.6)
	add_child(_trail)
	_orient()


func _orient() -> void:
	if velocity.length() > 0.1:
		look_at(global_position + velocity, Vector3.UP if abs(velocity.normalized().y) < 0.98 else Vector3.FORWARD)


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if _stuck:
		return
	velocity.y -= gravity * delta
	var from := global_position
	var to := from + velocity * delta
	# Dövüşçüler
	for f in targets:
		if not is_instance_valid(f) or f == shooter or not f.alive:
			continue
		var c: Vector3 = f.center()
		var seg := to - from
		var t: float = clamp((c - from).dot(seg) / max(seg.length_squared(), 0.0001), 0.0, 1.0)
		var p := from + seg * t
		if p.distance_to(c) < HIT_RADIUS:
			hit.emit(shooter, f, p, velocity.normalized())
			queue_free()
			return
	# Dünya
	var q := PhysicsRayQueryParameters3D.create(from, to + velocity.normalized() * 0.7, Fighter.LAYER_WORLD)
	var w := get_world_3d().direct_space_state.intersect_ray(q)
	if w:
		global_position = w.position - velocity.normalized() * 0.5
		_stuck = true
		_trail.emitting = false
		if style == "pom":
			queue_free()
			return
		_life = 1.6
		var tw := create_tween()
		tw.tween_interval(1.1)
		tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.4)
		return
	global_position = to
	_orient()
	if global_position.y < -30.0:
		queue_free()
