extends Node
## Memotret rak (dua halaman), kulkas, dan bahan di talenan untuk pemeriksaan mata.
func _ready() -> void:
	var m = get_parent(); G.s.seen_help = true
	RenderingServer.render_loop_enabled = false      # perlu --fixed-fps 60
	await get_tree().create_timer(.5).timeout; m.start_mode({"t":"free","r":""}); await get_tree().create_timer(1.0).timeout; var g = m.cook; var dir := OS.get_environment("SHOT")
	if OS.has_environment("SFXLOG"): Sfx.log_on = true
	var J: Array = [["shelf", 0, .35], ["shelf", 0, .95], ["shelf", 0, -.6], ["shelf", 1, .35], ["shelf", 1, .95], ["fridge", 1, 99.0]]
	if DisplayServer.get_name() == "headless": J = []
	for q in J:
		g.K.set_page(q[1]); g.go_focus(q[0], q[2])
		if q[0] == "fridge": g.K.fridge_door.rotation_degrees.y = 100
		await get_tree().create_timer(1.6).timeout; await snap("%s/rak_%d.png" % [dir, J.find(q)])
	g.K.fridge_door.rotation_degrees.y = 0
	for id in OS.get_environment("IDS").split(",", false):
		await g.take(id); await snap("%s/pegang_%s.png" % [dir, id])
		if Db.ing[id].forms != "":
			await g.to_board()
			if not g.board.peeled: await g.peel()
			await g.choose_form(Db.ing[id].forms[0])
			for i in Db.STROKES[Db.ing[id].forms[0]]: g.chop(); await get_tree().create_timer(.3).timeout; if i == 3: await snap("%s/potong_%s.png" % [dir, id])
			await get_tree().create_timer(1.0).timeout; await g.from_board(); await g.to_vessel("pan"); await get_tree().create_timer(.6).timeout; await snap("%s/wajan_%s.png" % [dir, id])
		else: await g.stow()
	if Sfx.log_on: g.set_level("pan", 3); g.set_level("pan", 5); g.K.set_page(0); g._oven_door(true); printerr("BUNYI ", Sfx.history.slice(-6))
	get_tree().quit()

func snap(f: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(f); RenderingServer.render_loop_enabled = false
