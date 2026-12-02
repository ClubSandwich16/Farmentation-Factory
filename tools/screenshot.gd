extends SceneTree
## Developer aid: starts the game, switches to a seed, points the camera and
## saves a screenshot. Needs a display (on a headless Linux box use
## xvfb-run with `--rendering-driver opengl3`):
##   godot -s tools/screenshot.gd -- <out.png> <seed> <zoom> <x> <y>
## x and y are world pixels (tile * 32).

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	GameLaunch.started = true  # skip the title screen
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	for i in 5:
		await process_frame
	scene.world.terrain.reseed(int(args[1]))
	var cam: Camera2D = scene.get_node("Camera")
	cam.zoom = Vector2.ONE * float(args[2])
	cam.position = Vector2(float(args[3]), float(args[4]))
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0])
	quit()
