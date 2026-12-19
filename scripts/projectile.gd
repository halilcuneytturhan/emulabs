class_name SpearShot
extends Node3D
## Fırlatılan yün mızrak. Basit balistik uçuş; dövüşçünün gövdesine
## yaklaşınca isabet sayılır, zemine/bloğa çarpınca saplanıp kalır.

signal hit(shooter: Fighter, victim: Fighter, point: Vector3, dir: Vector3)

const GRAVITY := 14.0
const SPEED := 24.0
const DRAG := 0.06

var style := "spear" ## spear | pom
var gravity := GRAVITY
const HIT_RADIUS := 0.95

var shooter: Fighter
var targets: Array = []
var velocity := Vector3.ZERO
var _life := 4.0
var _stuck := false
var _fresh := true
var _trail: CPUParticles3D
var _spin := 0.0
var _quiver := 0.0
var _stuck_basis := Basis.IDENTITY
var _victim: Fighter
var _attach := Transform3D.IDENTITY


## Balistik çözüm: verilen hızla hedefe ulaşan alçak yay yönü.
static func solve(from: Vector3, to: Vector3, v: float) -> Vector3:
	var d := to - from
	var flat := Vector3(d.x, 0, d.z)
	var x := flat.length()
	if x < 0.01:
		return d.normalized()
	var y := d.y
	var g := GRAVITY
	var disc := v * v * v * v - g * (g * x * x + 2.0 * y * v * v)
	var ang := PI / 4.0
	if disc >= 0.0:
		ang = atan((v * v - sqrt(disc)) / (g * x))
	return (flat.normalized() * cos(ang) + Vector3.UP * sin(ang)).normalized()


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
	_trail.amount = 40
	_trail.lifetime = 0.45
	_trail.local_coords = false
	_trail.gravity = Vector3(0, -1.5, 0)
	_trail.initial_velocity_min = 0.2
	_trail.initial_velocity_max = 0.8
	_trail.spread = 180
	_trail.scale_amount_min = 0.6
	_trail.scale_amount_max = 1.2
	var m := SphereMesh.new()
	m.radius = 0.12
	m.height = 0.24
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


## İsabet noktası ile gövde arasında duvar yok mu?
func _clear(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, Fighter.LAYER_WORLD)).is_empty()


func _orient() -> void:
	if velocity.length() > 0.1:
		look_at(global_position + velocity, Vector3.UP if abs(velocity.normalized().y) < 0.98 else Vector3.FORWARD)


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if _victim:
		# Rakibe saplanmış: onunla birlikte hareket eder
		if is_instance_valid(_victim) and _victim.torso and not _victim.popped:
			global_transform = _victim.torso.global_transform * _attach
		else:
			queue_free()
		return
	if _stuck:
		# Saplanınca titreme (sönümlü salınım)
		_quiver = maxf(0.0, _quiver - delta * 2.2)
		var w := sin(_life * 55.0) * 0.12 * _quiver
		global_basis = _stuck_basis * Basis(Vector3.RIGHT, w)
		return
	if _fresh:
		# Atan duvara dayanmışsa namlu/uç duvarın içinde kalır: atış duvarın önünden başlar
		_fresh = false
		if is_instance_valid(shooter) and shooter.torso:
			var muzzle := PhysicsRayQueryParameters3D.create(shooter.center(), global_position, Fighter.LAYER_WORLD)
			var wall := get_world_3d().direct_space_state.intersect_ray(muzzle)
			if wall:
				global_position = wall.position + (shooter.center() - global_position).normalized() * 0.05
	# Yerçekimi + hafif hava sürtünmesi
	velocity.y -= gravity * delta
	velocity -= velocity * DRAG * delta
	var from := global_position
	var to := from + velocity * delta
	# Arada duvar varsa arkasındaki dövüşçüye isabet sayılmaz
	var reach := to
	var block := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Fighter.LAYER_WORLD))
	if block:
		reach = block.position
	# Dövüşçüler (uç noktasının izlediği doğru parçası)
	for f in targets:
		if not is_instance_valid(f) or f == shooter or not f.alive:
			continue
		var c: Vector3 = f.center()
		var seg := reach - from
		var t: float = clamp((c - from).dot(seg) / max(seg.length_squared(), 0.0001), 0.0, 1.0)
		var p := from + seg * t
		if p.distance_to(c) < HIT_RADIUS and _clear(p, c):
			hit.emit(shooter, f, p, velocity.normalized())
			if style == "pom" or not f.alive or f.popped:
				queue_free()
				return
			# Mızrak gövdeye saplanır, kısa süre sonra düşer
			global_position = p - velocity.normalized() * 0.35
			_victim = f
			_attach = f.torso.global_transform.affine_inverse() * global_transform
			_trail.emitting = false
			_life = 0.9
			var tw := create_tween()
			tw.tween_interval(0.6)
			tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3)
			return
	# Dünya
	var q := PhysicsRayQueryParameters3D.create(from, to + velocity.normalized() * 0.7, Fighter.LAYER_WORLD)
	var w := get_world_3d().direct_space_state.intersect_ray(q)
	if w:
		if style == "pom":
			queue_free()
			return
		var n: Vector3 = w.normal
		var vd := velocity.normalized()
		# Çok sığ açıyla gelirse seker, yoksa hızına göre derin saplanır
		if absf(vd.dot(n)) < 0.22 and velocity.length() > 8.0:
			velocity = velocity.bounce(n) * 0.45
			global_position = w.position + n * 0.1
			_spin += 6.0
			_orient()
			return
		var depth := clampf(velocity.length() / SPEED, 0.3, 1.0) * 0.55
		global_position = w.position - vd * (0.7 - depth)
		_stuck = true
		_stuck_basis = global_basis
		_quiver = 1.0
		_trail.emitting = false
		_life = 2.2
		var tw2 := create_tween()
		tw2.tween_interval(1.7)
		tw2.tween_property(self, "scale", Vector3.ONE * 0.01, 0.45)
		return
	global_position = to
	_orient()
	# Uçuşta kendi ekseninde hafif dönüş
	_spin += delta * 9.0
	rotate_object_local(Vector3.FORWARD, _spin)
	if global_position.y < -30.0:
		queue_free()
