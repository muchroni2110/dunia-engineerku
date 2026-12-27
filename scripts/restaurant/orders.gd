extends RefCounted
## RestaurantManager: antrean pesanan, batas waktu, kepuasan pelanggan.
const MENU := ["mata_sapi","tumis_kangkung","nasgor_dasar","telur_rebus","bulgogi"]
const GUEST := ["Meja 2","Meja 5","Meja 7","Teras 1","Bar 3","Meja 9"]
var list: Array = []; var total := 0

func begin(n: int, m: Dictionary) -> void:
	total = n; var sd := int(m.get("id", "5.1").split(".")[-1]) if not m.is_empty() else int(Time.get_unix_time_from_system() / 3600.0)
	for i in n:
		var r: String = MENU[(sd + i * 2) % MENU.size()] if not (i == 0 and n == 1) else "mata_sapi"
		var t = 150.0 + Db.recipes[r].ing.size() * 28.0 + i * 170.0
		list.append({"r":r,"who":GUEST[(sd + i) % GUEST.size()],"t":t,"max":t,"wait":i})

func current() -> Dictionary: return list[0] if list.size() > 0 else {}
func left() -> int: return list.size()
func tick(dt: float) -> void: for o in list: o.t -= dt

func serve(score: float) -> float:
	var o: Dictionary = list.pop_front(); var tm := clampf(o.t / o.max * 2.2, 0.0, 1.0)
	return clampf(score * .72 + tm * 28.0, 0.0, 100.0)
