extends Node3D
## A lit 25 m saltstone wall seen square-on through an orthographic camera,
## for spec 011 ATM-5/ATM-9: `make shots` captures it as probe_wall and
## shot_stats measures how alike neighbouring 2.5 m tiles look.
##
## The wall's face spans 25 x 14.0625 m (16:9) from a tile corner, so tile
## edges fall on every 1/10 of the image across and every 2.5 m up from the
## bottom. `axis` turns the whole rig (wall, camera, light) so each triplanar
## projection is probed: z (a wall facing +z), x (facing +x), y (a floor).

const WIDTH := 25.0
const HEIGHT := WIDTH * 9.0 / 16.0

@export_enum("z", "x", "y") var axis := "z"


func _ready() -> void:
	var main_script: GDScript = load("res://main.gd")
	var maker: Node3D = main_script.new()
	maker.stone_shader = false
	maker._load_textures()
	var material: Material = maker._make_material(maker.KEEP_STONE_COLOR, 1.0, true, maker.saltstone_texture)
	var pivot := Node3D.new()
	add_child(pivot)
	match axis:
		"x":
			pivot.rotation.y = deg_to_rad(90.0)    # local +z faces +x; local x runs to -z
		"y":
			pivot.rotation.x = deg_to_rad(-90.0)   # local +z faces up; local y runs to -z
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(WIDTH, HEIGHT, 1.0)
	wall.mesh = box
	wall.material_override = material
	wall.position = Vector3(WIDTH * 0.5, HEIGHT * 0.5, -0.5)
	pivot.add_child(wall)
	if not OS.get_cmdline_user_args().has("--no-stone-shader"):   # the before view
		StoneMaterial.upgrade(self, [maker.saltstone_texture])
	maker.free()

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = WIDTH
	camera.position = Vector3(WIDTH * 0.5, HEIGHT * 0.5, 20.0)
	pivot.add_child(camera)
	camera.make_current()

	# A low raking light from the upper left, as a lantern beside the wall would.
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(deg_to_rad(-35.0), deg_to_rad(-40.0), 0.0)
	light.light_energy = 1.4
	pivot.add_child(light)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.35, 0.35, 0.35)
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
