extends Node3D
## Karakter chef utuh untuk layar pemilihan (gaya tanpa wajah). Chef muslimah: hijab menutup rambut, leher, dada; lengan sampai pergelangan.
func build(f: bool, color: String, apron: String, sleeve: String, acc: String, hold := false) -> void:
	for c in get_children(): c.queue_free()
	var cd: Array = G.COLORS[color]; var cloth := Mk.food(Color(str(cd[1])), 260, .02, .04); var trim := Mk.food(Color(str(cd[2])), 200, .05, .05)
	var skin := Mk.food(Color("e6b594") if f else Color("d8a27a"), 30, .3, .025); var sc := .94 if f else 1.0; scale = Vector3.ONE * sc
	var w := .92 if f else 1.06
	# badan
	Mk.put(self, Mk.loft([[Vector3(0,.72,0),.19*w,.125],[Vector3(0,.86,0),.182*w,.125],[Vector3(0,1.0,0),.17*w,.118],[Vector3(0,1.14,.004),.186*w,.128],[Vector3(0,1.27,.004),.2*w,.126],[Vector3(0,1.35,0),.19*w,.108],[Vector3(0,1.4,-.004),.135*w,.085],[Vector3(0,1.425,-.004),.075,.066],[Vector3(0,1.47,-.002),.062,.06]], 40), cloth)
	# kerah, kancing, lis
	if not f: Mk.put(self, Mk.lathe([.066,1.42, .07,1.421, .069,1.468, .065,1.47, .06,1.462], 30), trim); Mk.put(self, Mk.loft([[Vector3(0,1.44,0),.048,.05],[Vector3(0,1.5,.002),.047,.05],[Vector3(0,1.56,.006),.05,.05]], 24), skin)
	for s in [-1, 1]:
		for i in 4: var y := 1.30 - i * .082; Mk.put(self, Mk.cyl(.0098, .0098, .008, 18), trim, Vector3(s * (.062 - i * .003), y, _front(y, w, s * .06) + .003), Vector3(82, 0, 0))
	var L := []
	for i in 9: var y2 := 1.40 - i * .06; L.append([Vector3(.092 - i * .002, y2, _front(y2, w, .092) + .001), .0028, .0028])
	Mk.put(self, Mk.loft(L, 8), trim)
	# rok/celana + celemek
	if f: Mk.put(self, Mk.loft([[Vector3(0,.8,0),.18,.128],[Vector3(0,.6,0),.212,.16],[Vector3(0,.35,0),.232,.182],[Vector3(0,.09,0),.25,.2],[Vector3(0,.085,0),.2,.16]], 44), Mk.food(Color("2b2f38"), 200, .03, .05))
	else:
		for s in [-1, 1]: Mk.put(self, Mk.loft([[Vector3(s*.085,.8,0),.1,.115],[Vector3(s*.095,.5,.004),.082,.088],[Vector3(s*.1,.12,0),.07,.074],[Vector3(s*.1,.075,0),.06,.065]], 26), Mk.food(Color("2b2f38"), 200, .03, .05))
	for s in [-1, 1]: Mk.put(self, Mk.blob(.048, .04, .105, .03, 2, 20, .8), Mk.mat(Color("191a1d"), .35), Vector3(s * .1, .042, .035))
	var A: Array = []; var b0 := 1.02 if apron == "pinggang" else 1.30
	for i in 12:
		var t := i / 11.0; var y3 := lerpf(b0, .46, t); var row := PackedVector3Array()
		var hw := 1.35 if y3 < 1.0 else lerpf(1.2, .5, clampf((y3 - 1.0) / .3, 0, 1))
		for j in 25:
			var a := (j / 24.0 - .5) * 2.0 * hw; var rx := lerpf(.186 * w, .235, clampf((1.0 - y3) / .55, 0, 1)); var rz := lerpf(.130, .185, clampf((1.0 - y3) / .55, 0, 1))
			if y3 > 1.0: rx = .19 * w; rz = .134
			var fold := .005 * sin(a * 11.0) * clampf((.95 - y3) * 2.4, 0, 1); row.append(Vector3(sin(a) * (rx + fold), y3, cos(a) * (rz + fold) + .003))
		A.append(row)
	var am: Material = trim.duplicate(); Mk.put(self, Mk.grid_mesh(A, false), am)
	Mk.put(self, Mk.lathe([.0,.985, .001,.985], 4), am)
	var belt := []
	for i in 41: var a2 := TAU * i / 40.0; belt.append([Vector3(sin(a2) * .196 * w, .995, cos(a2) * .139), .0065, .021])
	Mk.put(self, Mk.loft(belt, 10), trim)
	for q in [[-.045, 1.0, 28.0], [.045, 1.0, -28.0], [-.02, .90, 8.0], [.022, .89, -9.0]]: Mk.put(self, Mk.blob(.036 if q[1] > .95 else .014, .015 if q[1] > .95 else .085, .010, .1, 3, 14, .8), trim, Vector3(q[0], q[1], .152), Vector3(0, 0, q[2]))
	# kepala
	var hy := 1.655 if f else 1.632
	Mk.put(self, Mk.loft([[Vector3(0,hy-.122,.018),.012,.014],[Vector3(0,hy-.112,.018),.045,.045],[Vector3(0,hy-.08,.012),.07,.074],[Vector3(0,hy-.03,.004),.082,.092],[Vector3(0,hy+.03,0),.084,.098],[Vector3(0,hy+.08,-.004),.07,.084],[Vector3(0,hy+.112,-.006),.03,.04],[Vector3(0,hy+.118,-.006),.004,.005]], 34), skin)
	if f:
		# hijab: selubung kepala dengan bukaan wajah lonjong + kain menutup leher, bahu, dada
		var P: Array = []
		for i in 26:
			var t2 := i / 25.0; var row2 := PackedVector3Array(); var y4 := lerpf(1.80, 1.12, pow(t2, .9))
			for j in 49:
				var a3 := TAU * j / 48.0; var fr := cos(a3)
				var rx2 := 0.0; var rz2 := 0.0; var cz := -.006
				if y4 > 1.52:
					var e := clampf((y4 - 1.655) / .142, -1, 1); rx2 = .099 * sqrt(maxf(0.0, 1.0 - e * e * .98)); rz2 = .116 * sqrt(maxf(0.0, 1.0 - e * e * .98))
					if y4 < 1.655: rx2 = maxf(rx2, .092); rz2 = maxf(rz2, .104)
				else: var u := (1.0 - smoothstep(1.30, 1.52, y4)); rx2 = lerpf(.092, .218, u); rz2 = lerpf(.104, .152, u); if y4 < 1.30: rx2 += (1.30 - y4) * .02
				var fold2 := (.008 * sin(a3 * 6.0 + y4 * 34.0) + .005 * sin(a3 * 11.0 - y4 * 46.0)) * (1.0 - smoothstep(1.40, 1.56, y4))
				var x := sin(a3) * (rx2 + fold2); var z := cos(a3) * (rz2 + fold2) + cz
				var yy := y4
				if y4 < 1.32: yy += .10 * absf(sin(a3)) * (1.0 - smoothstep(1.12, 1.32, y4)) - .02 * fr * (1.0 - smoothstep(1.12, 1.32, y4))
				# bukaan wajah
				var fx := x / .066; var fy := (y4 - 1.648) / .092
				if fr > 0.0 and fx * fx + fy * fy < 1.0: z = -.02
				row2.append(Vector3(x, yy, z))
			P.append(row2)
		var hm := Mk.food(Color(str(cd[2])) if color != "navy" and color != "hitam" else Color("f0e9dc"), 160, .04, .05); Mk.put(self, Mk.grid_mesh(P), hm)
		var rim := []
		for i in 37: var a4 := TAU * i / 36.0; rim.append([Vector3(sin(a4) * .069, 1.648 + cos(a4) * .095, .088 - .012 * absf(cos(a4)) - .030 * absf(sin(a4))), .008, .010])
		Mk.put(self, Mk.loft(rim, 10), hm)
	else:
		for s in [-1, 1]: Mk.put(self, Mk.blob(.012, .026, .016, .05, 2, 14), skin, Vector3(s * .086, hy - .005, -.004))
		var hair := Mk.food(Color("241d1a"), 46, .45, .4)
		Mk.put(self, Mk.loft([[Vector3(0,hy-.06,-.052),.07,.052],[Vector3(0,hy-.01,-.036),.088,.072],[Vector3(0,hy+.05,-.014),.092,.096],[Vector3(0,hy+.10,-.01),.078,.092],[Vector3(0,hy+.125,-.01),.03,.04]], 30), hair)
		for i in 9: Mk.put(self, Mk.blob(.026, .016, .03, .3, i, 14), hair, Vector3(-.072 + i * .018, hy + .082 + .008 * sin(i * 2.0), .082 - .016 * absf(i - 4) * .5), Vector3(30, i * 25.0, -30 + i * 8.0))
	if acc != "tanpa":
		var y5 := hy + .072; Mk.put(self, Mk.lathe([.098,y5, .101,y5+.001, .103,y5+.058, .099,y5+.06], 40), cloth if color == "putih" else Mk.food(Color("f1efea"), 260, .02, .04), Vector3(0, 0, -.004), Vector3(-5, 0, 0))
		if acc == "topi": Mk.put(self, Mk.lathe([.099,y5+.056, .128,y5+.075, .142,y5+.105, .134,y5+.135, .10,y5+.155, .05,y5+.163, 0,y5+.165], 60, 11, .035), Mk.food(Color("f1efea"), 200, .02, .04), Vector3(0, 0, -.004), Vector3(-5, 0, 0))
	# lengan
	for s in [-1, 1]:
		var sh := Vector3(s * .185 * w, 1.33, 0); var el: Vector3; var wr: Vector3
		if hold and s == 1: el = Vector3(.262 * w, 1.08, .05); wr = Vector3(.225, 1.24, .235)
		else: el = Vector3(s * .268 * w, 1.075, .0); wr = Vector3(s * .16, .99, .205) if f else Vector3(s * .25 * w, .90, .125)
		var R := []; var full: bool = f or sleeve == "panjang"
		for i in 15:
			var t3 := i / 14.0; var q2: Vector3 = sh.lerp(el, t3 * 2.0) if t3 < .5 else el.lerp(wr, (t3 - .5) * 2.0); var m := sh.lerp(wr, t3).lerp(q2, .86)
			if not full and t3 > .72: break
			R.append([m, lerpf(.072, .040, pow(t3, .8)) + .0025 * sin(i * 2.2), lerpf(.072, .040, pow(t3, .8)) + .0025 * cos(i * 1.7)])
		R.push_front([sh + Vector3(-s * .035, .055, 0), .064, .066]); R.push_front([sh + Vector3(-s * .085, .085, 0), .03, .045]); Mk.put(self, Mk.loft(R, 26), cloth)
		var d := (wr - el).normalized()
		if full: Mk.put(self, Mk.loft([[wr - d * .035, .043, .043], [wr - d * .034, .046, .046], [wr + d * .012, .045, .045], [wr + d * .013, .036, .036]], 24), trim)
		else: Mk.put(self, Mk.loft([[el + d * .03, .040, .040], [wr - d * .05, .030, .030], [wr + d * .02, .025, .023]], 20), skin); Mk.put(self, Mk.loft([[el.lerp(wr, .40) , .052, .052], [el.lerp(wr, .41), .055, .055], [el.lerp(wr, .60), .054, .054], [el.lerp(wr, .61), .047, .047]], 24), trim)
		# tangan sederhana mengepal
		var hp := wr + d * .055; Mk.put(self, Mk.loft([[wr, .026, .022], [wr + d * .03, .033, .024], [hp + d * .02, .036, .028], [hp + d * .045, .028, .026], [hp + d * .055, .01, .01]], 18), skin)
		for i in 4: Mk.put(self, Mk.blob(.0088, .019, .0105, .05, i, 12), skin, hp + d * .03 + Vector3(-s * .024 + (i - 1.5) * .0, .018 - i * .0125, .014), Vector3(0, 0, 70))
		if hold and s == 1:
			var sp := load("res://scripts/player/hands.gd").make_tool("spatula") as Node3D; add_child(sp); sp.position = hp + d * .015 + Vector3(-.02, .0, .02); sp.rotation_degrees = Vector3(98, 0, -8)
	for c in get_children(): if c is MeshInstance3D: c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _front(y: float, w: float, x: float) -> float:
	var t := [[.72,.19,.125],[.86,.182,.125],[1.0,.17,.118],[1.14,.186,.128],[1.27,.2,.126],[1.35,.19,.108],[1.42,.12,.075]]
	for i in t.size() - 1:
		if y >= t[i][0] and y <= t[i + 1][0]:
			var k := inverse_lerp(t[i][0], t[i + 1][0], y); var rx := lerpf(t[i][1], t[i + 1][1], k) * w; var rz := lerpf(t[i][2], t[i + 1][2], k); return rz * sqrt(maxf(0.0, 1.0 - x * x / (rx * rx)))
	return .1
