extends RefCounted
class_name IngredientStorage
## Persediaan bahan: jumlah (gram) dan kesegaran (0..100) menurut tempat simpan.
## Tidak ada unsur acak. Rak diisi ulang tiap sesi dapur, jadi resep dan misi lama tidak pernah terhambat.
const LIFE_H := {"j":8760.0, "d":4380.0, "b":2190.0, "c":120.0, "f":72.0}   # umur simpan wajar di tempatnya (jam)
const OUT_H := {"Daging":2.0, "Makanan laut":2.0, "Telur":2.0, "Susu":2.0}     # batas aman di suhu ruang (USDA: 2 jam)
var stock := {}      # id -> gram tersisa
var out := {}        # id -> menit masak bahan berada di luar penyimpanan
var day := 0.0

func capacity(d: Dictionary) -> float: return maxf(d.gpu * 12.0, 1500.0) if not d.u in ["g", "ml"] else 2000.0
func reset(ing: Dictionary) -> void:
	stock.clear(); out.clear()
	for id in ing: stock[id] = capacity(ing[id])
func left(id: String) -> float: return stock.get(id, 0.0)
func take(id: String, g: float, d: Dictionary) -> float:
	## ambil dari rak; bila kurang, rak langsung diisi ulang supaya permainan tidak macet
	if stock.get(id, 0.0) < g: stock[id] = maxf(capacity(d), g)
	stock[id] -= g; out[id] = 0.0; return g
func put_back(id: String, g: float) -> void: stock[id] = stock.get(id, 0.0) + g
func tick(ids: Array, cook_minutes: float) -> void:
	for id in ids: out[id] = out.get(id, 0.0) + cook_minutes
func freshness(id: String, d: Dictionary) -> float:
	var lim: float = OUT_H.get(d.cat, 24.0 if d.st in ["c", "f"] else 720.0) * 60.0; return clampf(100.0 * (1.0 - out.get(id, 0.0) / lim), 0.0, 100.0)
func shelf_life(d: Dictionary) -> String:
	var h: float = LIFE_H[d.st]; return "±%d hari" % int(h / 24.0) if h < 1400.0 else "±%d bulan" % int(h / 730.0)
