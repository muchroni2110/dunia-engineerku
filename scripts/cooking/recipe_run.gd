extends RefCounted
## Menjalankan satu resep langkah demi langkah berdasarkan keadaan dapur sebenarnya.
var r: Dictionary
var i := 0                 # langkah aktif, 0 = persiapan
var steps: Array = []
var V := {}                # nama -> vessel
var ready_items := {}      # id -> true jika sudah disiapkan
var peak_ok := true

func _init(rec: Dictionary, vessels: Dictionary) -> void:
	r = rec; V = vessels
	steps.append({"a":"prep","t":"Siapkan semua bahan"})
	for s in r.st:
		var h: PackedStringArray = str(s).split("|")
		var w := h[0].split(" ")
		var d := {"a":w[0],"hint":h[1] if h.size() > 1 else ""}
		if w[0] == "garnish": d.ids = w[1].split(",")
		elif w.size() > 1: d.v = w[1]
		if w[0] == "add": d.ids = w[2].split(",")
		if w[0] in ["heat","reduce"]: d.x = float(w[2])
		if w[0] == "cook": d.id = w[2]; d.m = w[3][0]; d.x = float(w[3].substr(1))
		d.t = text(d)
		steps.append(d)

func names(ids) -> String:
	var a: Array = []
	for x in ids: a.append(Db.ing[x].n.to_lower())
	if a.size() > 3: return ", ".join(a.slice(0, 2)) + ", +%d lagi" % (a.size() - 2)
	return " & ".join(a) if a.size() == 2 else ", ".join(a)

func text(d: Dictionary) -> String:
	var vn: String = {"pan":"wajan","pot":"panci","oven":"oven"}.get(d.get("v",""), "")
	match d.a:
		"add": return "Masukkan %s ke %s" % [names(d.ids), vn]
		"heat": return "Panaskan %s sampai %d°C" % [vn, d.x]
		"boil": return "Didihkan isi %s" % vn
		"reduce": return "Susutkan cairan di %s" % vn
		"cook":
			var n: String = Db.ing[d.id].n.to_lower()
			if d.m == "b": return "Masak %s sampai kecokelatan" % n
			if d.m == "t": return "Masak %s sampai inti %d°C" % [n, d.x]
			return ("Tumis %s sampai harum" if Db.ing[d.id].k == "a" else "Masak %s sampai matang") % n
		"emul": return "Aduk saus sampai mengilap dan menyatu"
		"plate": return "Sajikan di piring"
		"garnish": return "Beri %s di piring" % names(d.ids)
	return ""

func progress(plate: Array) -> float:
	if i >= steps.size(): return 1.0
	var s: Dictionary = steps[i]
	var v = V.get(s.get("v",""))
	match s.a:
		"prep":
			var n := 0; var ok := 0
			for x in r.ing:
				n += 1
				if ready_items.has(x[0]) or _in_any(x[0], plate): ok += 1
			return float(ok) / maxf(n, 1.0)
		"add":
			var c := 0
			for id in s.ids: if v.had.has(id) or _on(id, plate): c += 1
			return float(c) / s.ids.size()
		"heat": return clampf((v.T - 28.0) / (s.x - 30.0), 0.0, 1.0)
		"boil": return clampf((v.T - 28.0) / 71.5, 0.0, 1.0) if v.water > 20.0 else 0.0
		"reduce": return clampf(s.x / maxf(v.water, 1.0), 0.0, 1.0)
		"cook":
			var b: Dictionary = v.find(s.id)
			if b.is_empty(): return 1.0 if _on(s.id, plate) else 0.0
			var val: float = {"c":b.c,"b":b.b,"t":b.T}[s.m]
			return clampf(val / s.x, 0.0, 1.0)
		"emul": return clampf(v.emul, 0.0, 1.0)
		"plate": return 1.0 if plate.size() > 0 else 0.0
		"garnish":
			var c2 := 0
			for id in s.ids: if _on(id, plate): c2 += 1
			return float(c2) / s.ids.size()
	return 0.0

func _on(id: String, plate: Array) -> bool:
	for b in plate: if b.id == id: return true
	return false

func _in_any(id: String, plate: Array) -> bool:
	for k in V: if V[k].had.has(id): return true
	return _on(id, plate)

func tick(plate: Array) -> bool:
	var moved := false
	while i < steps.size() and progress(plate) >= 0.999:
		i += 1; moved = true
	return moved

func done() -> bool: return i >= steps.size()
