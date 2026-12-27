extends Node
## GameManager + ProgressionManager + SaveManager.
signal changed
const PATH := "user://rcs_save.json"
const RANKS := [[1,"Kitchen Beginner"],[6,"Junior Cook"],[11,"Home Chef"],[21,"Skilled Cook"],[31,"Professional Chef"],[41,"Master Chef"]]
const COLORS := {"putih":["Putih klasik","f1efea","243447"],"merah":["Merah marun","7a2233","2a1218"],"hijau":["Hijau zaitun","5f7f52","27382a"],"cokelat":["Cokelat kayu","9a7350","3d2b1f"],"navy":["Biru navy","2c3f5c","d9a441"],"hitam":["Hitam emas","25262a","d9a441"]}
const SHOP := [["warna_navy","Seragam biru navy",250,"shirt"],["warna_hitam","Seragam hitam emas",600,"shirt"],["wajan_tembaga","Wajan tembaga",400,"cooking-pot"],["wajan_merah","Wajan enamel merah",300,"cooking-pot"],["piring_navy","Piring biru glasir",200,"utensils"],["piring_batu","Piring batu hitam",350,"utensils"],["celemek_bib","Celemek penuh",150,"shirt"],["tanaman","Dekorasi tanaman ekstra",180,"sparkles"]]
const ACH := {"masak1":["Masakan pertama","Selesaikan satu hidangan"],"bintang5":["Lima bintang","Raih 5 bintang"],"masak10":["Juru masak rajin","Sajikan 10 hidangan"],"pisau":["Tangan stabil","Potongan dengan keseragaman 90%+"],"bab1":["Dasar dikuasai","Selesaikan Bab 1"],"rendang":["Penjaga api kecil","Rendang dengan nilai 85+"],"resto":["Restoran ramai","Layani 10 pesanan"],"kreator":["Pencipta resep","Simpan resep buatanmu"]}
var s := {}
var mode := {}              # konteks permainan yang akan dimulai

func _ready() -> void:
	s = {"chef":"f","color":"putih","apron":"pinggang","sleeve":"panjang","acc":"topi","kitchen":"rumah","xp":0,"coins":100,"done":{},"best":{},"custom":[],"owned":["warna_putih","warna_merah","warna_hijau","warna_cokelat","wajan_hitam","piring_putih","celemek_pinggang"],"pan":"hitam","plate":"putih","ach":[],"dishes":0,"orders":0,"hist":[],"q":-1,"vol":0.8,"sens":1.0,"daily":"","tips":[],"seen_help":false,"name":"Chef"}
	if FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary: for k in d: s[k] = d[k]

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(s)); f.close()
	changed.emit()

func quality() -> int:
	if s.q >= 0: return int(s.q)
	return 1 if is_touch() else 2

func is_touch() -> bool:
	if OS.has_feature("web"): return bool(JavaScriptBridge.eval("matchMedia('(pointer:coarse)').matches", true))
	return false

func level() -> int:
	var l := 1; var x: float = s.xp
	while l < 50 and x >= need(l): x -= need(l); l += 1
	return l

func need(l: int) -> float: return 100.0 + l * 40.0

func xp_in() -> float:
	var l := 1; var x: float = s.xp
	while l < 50 and x >= need(l): x -= need(l); l += 1
	return x

func rank() -> String:
	var r := ""
	for x in RANKS: if level() >= x[0]: r = x[1]
	return r

func gain(xp: int, coins: int) -> void:
	s.xp += xp; s.coins += coins

func achieve(k: String) -> bool:
	if k in s.ach: return false
	s.ach.append(k); return true

func unlocked(ch: int) -> bool:
	if ch == 0: return true
	var n := 0
	for m in Db.chapters[ch - 1].m: if s.done.has(m.id): n += 1
	return n >= int(ceil(Db.chapters[ch - 1].m.size() * 0.6))

func today() -> String: return Time.get_date_string_from_system()

func daily() -> Dictionary:
	var n := int(Time.get_unix_time_from_system() / 86400.0)
	var L := [
		{"n":"Hari Sayur","r":["sayur_sop","tumis_kangkung"],"g":[["score",80]]},
		{"n":"Tantangan Laut","r":["salmon_mentega","pad_thai"],"g":[["score",75]]},
		{"n":"Tanpa Sisa","r":["nasgor_dasar","sayur_sop"],"g":[["score",70],["waste",15]]},
		{"n":"Telur Sempurna","r":["telur_rebus","mata_sapi"],"g":[["score",90]]},
		{"n":"Ahli Bumbu","r":["telur_balado","bulgogi","nasgor_kampung"],"g":[["cat",0,90]]},
		{"n":"Menu Sehat","r":["bibimbap","sayur_sop"],"g":[["score",80]]},
		{"n":"Masak Kilat","r":["mata_sapi","tumis_kangkung"],"g":[["score",70],["time",240]]}]
	var d: Dictionary = L[n % L.size()].duplicate(true)
	d.id = "daily"; d.t = "dish"; d.r = d.r[(n / 7) % d.r.size()]; d.xp = 120; d.c = 80
	return d
