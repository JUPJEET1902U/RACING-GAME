extends SceneTree
## Run with a real rendering driver. Pass -- /path/to/output and optional "quick".
const SECTORS = [-42, 92, 246, 390, 561, 792, 886, 1116, 1330, 1620, 1912, 2140, 2405, 2590]
var game
var out: String
var quick: bool
var viewport: RID

func _initialize():
	call_deferred("run")

func render_frame():
	await process_frame
	await RenderingServer.frame_post_draw

func capture(label: String):
	root.get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), .96)

func pose(distance: float):
	for car in game.cars:
		car.meters = distance + 13.0 * car.id
		car.offset = 0. if !car.id else (-3. if car.id%2 else 2.8)
		car.velocity = 55.
		car.render(game.road, 0.1)
	game.follow_x = 0.
	game.chase(.01667)
	game.hud.queue_redraw()

func run():
	var args = OS.get_cmdline_user_args()
	out = args[0]
	quick = args.has("quick")
	DirAccess.make_dir_recursive_absolute(out)
	var start = Time.get_ticks_msec()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.first_run = false
	viewport = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	print("Setup ms ",Time.get_ticks_msec()-start)
	await render_frame()
	print("First frame ms ",Time.get_ticks_msec()-start)
	capture("menu")
	game.start(false)
	game.state = "race"
	game.count = 0
	game.race.clock = 28.
	game.audio.gear = 4
	game.audio.rpm = 6080.
	var log_file = FileAccess.open(out.path_join("profile.csv"), FileAccess.WRITE)
	log_file.store_line("tier,m,frame,wall_ms,render_cpu_ms,render_gpu_ms,calls,primitives,shadow_calls,shadow_primitives,static_bytes,render_bytes,shader_compiles")
	for tier in ["high", "fast"]:
		game.low = tier == "fast"
		game.quality()
		game.cam.fov = 58.225
		for distance in SECTORS:
			for i in (1 if quick else 6):
				var time = Time.get_ticks_usec()
				pose(distance + i * 55. / 60.)
				await render_frame()
				var elapsed = (Time.get_ticks_usec()-time)/1000.
				var visible = Viewport.RENDER_INFO_TYPE_VISIBLE
				var shadows = Viewport.RENDER_INFO_TYPE_SHADOW
				var calls = Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME
				var tris = Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME
				log_file.store_csv_line(PackedStringArray([tier,str(distance),str(i),str(elapsed),
					str(RenderingServer.viewport_get_measured_render_time_cpu(viewport)),
					str(RenderingServer.viewport_get_measured_render_time_gpu(viewport)),
					str(root.get_render_info(visible,calls)),str(root.get_render_info(visible,tris)),
					str(root.get_render_info(shadows,calls)),str(root.get_render_info(shadows,tris)),
					str(OS.get_static_memory_usage()),str(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
					str(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))]))
			capture(tier + str(distance))
		log_file.flush()
		if quick: break
	game.low = false
	game.quality()
	game.close = true
	pose(177.)
	game.chase(1.)
	await render_frame()
	capture("close")
	game.hud.hide()
	pose(270.)
	game.cam.position = game.road.at(236,-64,61).origin
	game.cam.look_at(game.road.at(343,0,0).origin)
	await render_frame()
	capture("overview")
	quit()
