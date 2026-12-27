extends RefCounted
## Penilaian transparan: 8 kategori, tiap nilai punya alasan yang bisa dibaca pemain.
const Vessel := preload("res://scripts/cooking/vessel.gd")
const CATS := ["Keseimbangan rasa","Tekstur","Kematangan","Penyajian","Teknik memasak","Ketepatan resep","Kebersihan dapur","Keamanan pangan"]

static func ideal_taste(r: Dictionary) -> Array:
	var bs: Array = []; var liquid := 0.0
	for x in r.ing:
		var d: Dictionary = Db.ing[x[0]]
		if d.k == "w":
			liquid += x[1] * (0.75 if r.get("cat","") == "Sup" or r.id == "ramen" else (0.35 if x[1] <= 300 else 0.0)); continue
		if d.k == "l": liquid += x[1] * d.p / 100.0 * 0.5
		if d.k == "o" and x[1] > 200: continue
		bs.append({"g":float(x[1]) * (1.0 - d.p / 100.0) if d.k == "l" else float(x[1]),"raw":float(x[1]),"d":d})
	return Vessel.taste_of(bs, liquid)

## ctx: {plate, water, had, wiped, garnish, cross, dirty, even, smoke, emul, drops, run_done, steps_done}
static func rate(r: Dictionary, c: Dictionary) -> Dictionary:
	var s := [100.0,100.0,100.0,100.0,100.0,100.0,100.0,100.0]
	var w: Array = [[],[],[],[],[],[],[],[]]
	var plate: Array = c.plate
	var tv = Vessel.taste_of(plate, c.get("water", 0.0))
	var names := ["asin","manis","asam","pedas","gurih"]
	if r.is_empty() or r.get("free", false):
		var sal: float = tv[0] + tv[4] * 0.05
		if sal < 0.35: s[0] -= 35; w[0].append("Kurang asin, masakan terasa hambar.")
		elif sal > 2.2: s[0] -= minf(60.0, (sal - 2.2) * 30.0); w[0].append("Terlalu asin.")
		if tv[1] > 18.0: s[0] -= 20; w[0].append("Terlalu manis untuk masakan utama.")
		if tv[3] > 14.0: s[0] -= 20; w[0].append("Pedasnya menutupi rasa lain.")
		if tv[4] < 2.0: s[0] -= 15; w[0].append("Kurang gurih. Coba bawang, kaldu, atau protein.")
	else:
		var idl := ideal_taste(r)
		for i in 5:
			var ref: float = maxf(idl[i], [0.5,3.0,2.0,3.0,4.0][i])
			var diff: float = (tv[i] - idl[i]) / ref
			if absf(diff) > 0.45:
				s[0] -= minf(28.0, (absf(diff) - 0.45) * [40.0,18.0,15.0,15.0,15.0][i])
				w[0].append(("Terlalu %s" if diff > 0 else "Kurang %s") % names[i] + " dibanding resep asli.")
	var mass := 0.0
	for b in plate: if not b.d.k in ["q","l","o","w"]: mass += b.g
	var burnt := 0.0
	for b in plate:
		if b.d.k in ["q","l","o","w"]: continue
		var share: float = clampf(b.g / maxf(mass, 1.0), 0.06, 1.0)
		var n: String = Db.ing[b.id].n
		if b.b > 1.8:
			burnt += share; s[2] -= 20.0 + 60.0 * share; s[0] -= 10.0 + 25.0 * share; w[2].append(n + " gosong.")
		if b.d.p > 0.0:
			if b.c < 0.9 and b.d.k != "r" and not (b.d.k in ["a","v"] and b.id != "kentang" and b.Tm < 45.0):
				s[2] -= (1.0 - b.c) * (25.0 + 60.0 * share); w[2].append("%s belum matang (%d%%)." % [n, int(b.c * 100)])
			if b.over > 0.8:
				s[1] -= minf(45.0, b.over * 12.0 * (0.5 + share)); w[1].append("%s terlalu lama dimasak, jadi kering dan alot." % n)
			elif b.d.k in ["v","s"] and b.c > 2.4:
				s[1] -= minf(40.0, (b.c - 2.4) * 14.0 * (0.4 + share)); w[1].append("%s terlalu lembek." % n)
		if b.f in ["i","d","c","k","p"] and b.even < 0.7:
			s[1] -= (0.7 - b.even) * 25.0; w[1].append("Potongan %s kurang seragam." % n.to_lower())
		if b.d.safe > 0.0:
			var saf: float = b.d.safe
			if b.id == "telur" and b.f == "e": saf = 66.0
			if b.id == "steak": saf = 57.0
			if b.Tm < saf - 1.0:
				s[7] -= 55.0; w[7].append("%s baru %d°C, batas aman %d°C." % [n, int(b.Tm), int(b.d.safe)])
	s[3] = 72.0
	if c.get("wiped", false): s[3] += 13.0
	else: w[3].append("Bibir piring belum dilap (+13).")
	if c.get("garnish", 0) > 0 or (not r.is_empty() and not _has_garnish(r)): s[3] += 15.0
	else: w[3].append("Tambahkan garnish segar (+15).")
	if burnt > 0.0: s[3] -= 25.0; w[3].append("Bagian gosong terlihat di piring.")
	if c.get("smoke", 0.0) > 40.0: s[4] -= minf(30.0, c.smoke / 8.0); w[4].append("Minyak sempat berasap. Turunkan api di bawah 220°C.")
	if c.get("even", 1.0) < 0.75: s[4] -= (0.75 - c.even) * 60.0; w[4].append("Irama pisau belum stabil. Potong dengan tempo teratur.")
	if c.get("skips", 0) > 0: s[4] -= minf(40.0, 9.0 * c.skips); w[4].append("%d langkah resep dilewati." % c.skips)
	var miss := 0
	if not r.is_empty() and not r.get("free", false):
		for x in r.ing:
			var got: float = c.had.get(x[0], 0.0)
			var df: float = absf(got - x[1]) / maxf(x[1], 0.01)
			var nm: String = Db.ing[x[0]].n
			if got <= 0.0: miss += 1; s[5] -= 14.0; w[5].append("%s tidak dipakai." % nm)
			elif df > 0.15: s[5] -= minf(12.0, df * 12.0); w[5].append("%s: %s, resep meminta %s." % [nm, Db.amount(x[0], got), Db.amount(x[0], x[1])])
			var fw: String = x[2] if x.size() > 2 else ""
			if got > 0.0 and fw != "" and c.forms.get(x[0], fw) != fw: s[5] -= 6.0; w[5].append("%s seharusnya %s." % [nm, Db.FORM_ADJ[fw]])
	if not c.get("hands", false): s[6] -= 25.0; w[6].append("Tangan belum dicuci sebelum memasak.")
	if c.get("unwashed", []).size() > 0: s[6] -= minf(35.0, 9.0 * c.unwashed.size()); w[6].append("Belum dicuci: " + ", ".join(c.unwashed) + ".")
	if c.get("cross", false): s[6] -= 20.0; s[7] -= 25.0; w[7].append("Talenan dan pisau bekas daging mentah dipakai untuk bahan lain tanpa dicuci.")
	var tot := 0.0; var wt := [1.5,1.1,1.6,0.8,1.0,1.4,0.8,1.3]; var sw := 0.0
	var good := ["Rasa seimbang.","Tekstur pas.","Semua bahan matang dengan baik.","Tampilan rapi dan menarik.","Teknik dan kontrol api bagus.","Takaran sesuai resep.","Dapur bersih.","Semua suhu aman."]
	for i in 8:
		s[i] = clampf(s[i], 0.0, 100.0); tot += s[i] * wt[i]; sw += wt[i]
		if w[i].is_empty(): w[i].append(good[i])
	tot /= sw
	if miss > 0: tot *= 1.0 - 0.6 * float(miss) / r.ing.size()
	if mass < 5.0: tot = 0.0
	if s[7] < 50.0: tot = minf(tot, 55.0)
	return {"s":s,"why":w,"total":tot,"stars":clampi(int(ceil((tot - 40.0) / 12.0)), 0, 5)}

static func _has_garnish(r: Dictionary) -> bool:
	for x in r.get("st", []): if str(x).begins_with("garnish"): return true
	return false
