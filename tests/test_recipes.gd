extends Node
## Robot koki: memainkan setiap resep lewat simulasi asli dan memeriksa hasilnya.
## Jalankan: godot --headless --path . res://tests/test_recipes.tscn
const Vessel := preload("res://scripts/cooking/vessel.gd")
const Run := preload("res://scripts/cooking/recipe_run.gd")
const Score := preload("res://scripts/cooking/score.gd")
func _ready() -> void:
	var bad := 0
	for id in Db.order:
		var r: Dictionary = Db.recipes[id]
		var V := {"pan":Vessel.new("pan"),"pot":Vessel.new("pot"),"oven":Vessel.new("oven")}
		var run := Run.new(r, V)
		for x in r.ing: run.ready_items[x[0]] = true
		var plate: Array = []; var had := {}; var t := 0.0; var water := 0.0; var log := ""
		while not run.done() and t < 16000.0:
			var st: Dictionary = run.steps[run.i]; var t0 := t
			var v = V.get(st.get("v",""))
			match st.a:
				"add":
					for i in st.ids:
						if v.had.has(i): continue
						var src = null
						for k in V: if V[k] != v and not V[k].find(i).is_empty(): src = V[k]
						if src: v.add(src.take_solids())
						else:
							v.add({"id":i,"f":Db.form_of(r,i),"g":Db.need(r,i)}); had[i] = Db.need(r,i)
							if Db.form_of(r,i) == "b": for q in ["tepung","telur","panko"]: had[q] = Db.need(r,q)
				"plate":
					var main = V.pan if V.pan.solids() > 0 else V.pot
					if V.oven.solids() > 0: main = V.oven
					if V.pot.solids() > V.pan.solids(): main = V.pot
					var a: Dictionary = main.take_all(); plate = a.mix; water = a.water if main.kind != "pot" or main.solids() >= 0 else 0.0
					plate = plate.filter(func(b): return not (b.id == "minyak" and b.raw > 200))
				"garnish":
					for i in st.ids: plate.append({"id":i,"f":Db.form_of(r,i),"g":Db.need(r,i),"raw":Db.need(r,i),"T":25.0,"Tm":25.0,"c":0.0,"b":0.0,"m":1.0,"over":0.0,"even":1.0,"d":Db.ing[i]}); had[i] = Db.need(r,i)
			run.tick(plate)
			# kendali api sederhana
			for k in V:
				var want := 0.0
				if st.get("v","") == k:
					match st.a:
						"heat": want = st.x + 12.0
						"boil","reduce": want = 400.0
						"cook":
							want = 165.0 if st.m == "c" else 185.0
							if st.m == "t": want = 150.0
							if V[k].bath(): want = 300.0
							if k == "oven": want = 235.0
				if k == "oven": V[k].level = clampf((want - 28.0) / 232.0 * 6.0, 0, 6)
				else: V[k].level = clampf((want - 28.0) * 4.5 / 260.0 + (want - V[k].T) / 14.0, 0.0, 5.5) if want > 0 else 0.0
				if st.a == "cook" and V[k].bath() and V[k].T > 98.0: V[k].level = 2.2
				if fmod(t, 12.0) < 2.0: V[k].stir()
				V[k].step(2.0)
			t += 2.0
			run.tick(plate)
			if run.i < run.steps.size() and t - t0 > 0 and OS.has_environment("V") and int(t) % 200 == 0: printerr("   ", t, " ", st.t, " T=", int(V.pan.T), "/", int(V.pot.T), " w=", int(V.pan.water), "/", int(V.pot.water), " p=", snapped(run.progress(plate), .01))
		var sc: Dictionary = Score.rate(r, {"plate":plate,"water":water,"had":had,"forms":{},"wiped":true,"garnish":1,"hands":true})
		var why := ""
		for i in 8: if sc.s[i] < 85: why += " | " + Score.CATS[i] + " " + str(int(sc.s[i])) + ": " + " ".join(sc.why[i])
		var ok: bool = run.done() and sc.total >= 80
		if not ok: bad += 1
		printerr("OK  " if ok else "GAGAL ", id, " t=", int(t / 60.0), "mnt skor=", int(sc.total), " langkah=", run.i, "/", run.steps.size(), why)
	printerr("SELESAI gagal=", bad, " dari ", Db.order.size())
	get_tree().quit(bad)
