extends Node3D
## Geliştirici testi: tek peluşun yürüyüş/zıplama animasyonu (yan kamera).
var f: Fighter
var cam: Camera3D
var t := 0.0

func _ready() -> void:
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("bfe3ff")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color.WHITE; env.ambient_light_energy = 0.6
	we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 30, 0); sun.shadow_enabled = true; add_child(sun)
	var g := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
	bs.size = Vector3(200, 1, 200); cs.shape = bs; g.add_child(cs); g.position.y = -0.5; add_child(g)
	Plush.add_mesh(g, Plush.box(Vector3(200, 1, 200)), Plush.wool(Color("9be37a"), 2.0))
	f = Fighter.new(); f.armed = false; var lk: Dictionary = (Plush.LOOKS[1] as Dictionary).duplicate(); lk["outfit"] = {"shoes": "altinspor"}; f.setup(lk, Vector3.ZERO, Vector3.RIGHT); add_child(f)
	cam = Camera3D.new(); add_child(cam)

func _physics_process(delta: float) -> void:
	t += delta
	f.move_input = Vector3(1, 0, 0) if t > 1.0 else Vector3.ZERO
	var c := f.center()
	cam.global_position = c + Vector3(2.6, 0.5, 2.6)
	cam.look_at(c + Vector3(0, -0.25, 0))
