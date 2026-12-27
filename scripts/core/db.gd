extends Node
## Basis data bahan, resep, dan misi (IngredientManager + RecipeManager).
const FORMS := {"i":"Iris","d":"Dadu","c":"Cincang","h":"Haluskan","g":"Geprek","p":"Potong","k":"Korek api","b":"Balut tepung","t":"Bentuk patty","r":"Giling pipih","e":"Pecahkan","u":"Suwir","s":"Sisir"}
const FORM_ADJ := {"":"utuh","i":"iris","d":"dadu","c":"cincang","h":"halus","g":"geprek","p":"potong","k":"korek api","b":"berbalut tepung","t":"patty","r":"pipih","e":"dipecah","s":"pipil"}
const THICK := {"i":3.0,"d":9.0,"c":2.0,"h":1.0,"g":8.0,"p":22.0,"k":3.0,"b":15.0,"t":18.0,"r":6.0,"e":6.0,"s":8.0}
const STROKES := {"i":7,"d":8,"c":10,"h":8,"g":3,"p":5,"k":8,"b":4,"t":4,"r":5,"e":1,"s":6}
var ing := {}
var recipes := {}
var order: Array = []
var chapters: Array = []

func _ready() -> void:
	load_all()

func load_all() -> void:
	for line in FileAccess.get_file_as_string("res://data/ingredients.txt").split("\n"):
		if line == "" or line[0] == "#": continue
		var a := line.split("|")
		var tv: Array = []
		for x in a[14].split(","): tv.append(float(x))
		ing[a[0]] = {"id":a[0],"n":a[1],"cat":a[2],"st":a[3],"u":a[4],"gpu":float(a[5]),"step":float(a[6]),"shape":a[7],
			"c1":Color(a[8]),"c2":Color(a[9]),"k":a[10],"p":float(a[11]),"br":float(a[12]),"th":float(a[13]),"tv":tv,
			"forms":a[15],"peel":a[16] == "1","safe":float(a[17]) if a[17] != "" else 0.0}
	for r in JSON.parse_string(FileAccess.get_file_as_string("res://data/recipes.json")):
		recipes[r.id] = r
		order.append(r.id)
	chapters = JSON.parse_string(FileAccess.get_file_as_string("res://data/missions.json"))

func recipe(id: String) -> Dictionary:
	if recipes.has(id): return recipes[id]
	for r in G.s.custom:
		if r.id == id: return r
	return {}

func form_of(r: Dictionary, id: String) -> String:
	for x in r.ing:
		if x[0] == id: return x[2] if x.size() > 2 else ""
	return ""

func need(r: Dictionary, id: String) -> float:
	for x in r.ing:
		if x[0] == id: return float(x[1])
	return 0.0

func amount(id: String, g: float) -> String:
	var d: Dictionary = ing[id]
	var n: float = g / d.gpu
	var t := ""
	if d.u in ["g","ml"]: t = str(int(round(n)))
	else:
		var w := int(floor(n + 0.02)); var f: float = n - w; var q := ""
		if f > 0.87: w += 1
		elif f > 0.62: q = "¾"
		elif f > 0.37: q = "½"
		elif f > 0.12: q = "¼"
		t = (str(w) if w > 0 or q == "" else "") + q
	return t + " " + d.u

func item_name(it: Dictionary) -> String:
	if it.has("mix"): return "Masakan di saringan"
	return ing[it.id].n + (" " + FORM_ADJ[it.f] if it.f != "" else "")
