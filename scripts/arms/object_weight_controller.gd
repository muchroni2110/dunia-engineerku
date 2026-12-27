extends RefCounted
## ObjectWeightController: kategori berat menentukan waktu gerak, inersia, dan jumlah tangan.
const LIGHT := 0; const MEDIUM := 1; const HEAVY := 2
static func category(g: float) -> int: return LIGHT if g < 90.0 else (MEDIUM if g < 900.0 else HEAVY)
static func slow(g: float) -> float: return [1.0, 1.18, 1.7][category(g)]
static func sag(g: float) -> float: return clampf(g / 1000.0, 0.0, 2.5) * .006     # tangan turun sedikit saat menerima beban
static func hands(g: float) -> int: return 2 if category(g) == HEAVY else 1
static func duration(d: float, g := 0.0) -> float: return clampf(.17 + d * .52, .20, .72) * slow(g)
