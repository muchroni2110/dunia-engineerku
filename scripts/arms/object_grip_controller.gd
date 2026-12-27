extends RefCounted
## ObjectGripController: jenis genggaman per benda, titik pegang, dan penempelan ke tulang pergelangan.
## Orientasi untuk tangan kanan; tangan kiri dicerminkan.
const KIND := {
	"ball":{"grasp":Vector3(-14, 16, -16),"carry":Vector3(4, 26, -58),"c":Vector3(0.004, 0, -.092)},
	"bottle":{"grasp":Vector3(4, 24, -84),"carry":Vector3(4, 24, -84),"c":Vector3(0, 0, -.088)},
	"bowl":{"grasp":Vector3(10, 30, -66),"carry":Vector3(10, 30, -66),"c":Vector3(0, 0, -.086)}}

static func profile(it: Dictionary, bowl: bool, node: Node3D) -> Dictionary:
	## kembalikan {kind, r, h, y (tinggi titik pegang dari alas), g}
	if it.has("mix"): return {"kind":"tool","r":.008,"y":0.0,"g":300.0}
	var sh: String = Db.ing[it.id].shape
	if bowl: return {"kind":"bowl","r":.052,"y":.026,"g":it.g + 180.0}
	if sh == "bottle":
		if it.id == "susu": return {"kind":"bottle","r":.036,"y":.085,"h":.05,"g":it.g + 400.0,"mouth":.195}
		if it.id == "krim": return {"kind":"bottle","r":.034,"y":.065,"h":.045,"g":it.g + 300.0,"mouth":.135}
		if it.id in ["santan"]: return {"kind":"bottle","r":.036,"y":.085,"h":.05,"g":it.g + 400.0,"mouth":.165}
		if it.id == "gochujang": return {"kind":"ball","r":.036,"y":.032,"g":it.g + 200.0}
		return {"kind":"bottle","r":.0305,"y":.078,"h":.045,"g":it.g + 350.0,"mouth":.228}
	if Db.ing[it.id].st == "j" and it.f == "": return {"kind":"bottle","r":.0415,"y":.055,"h":.025,"g":it.g + 150.0,"mouth":.125}
	var mn := Vector3.ONE * 9; var mx := Vector3.ONE * -9
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var tr := Transform3D.IDENTITY; var p: Node = m
		while p != node: tr = p.transform * tr; p = p.get_parent()
		var b: AABB = tr * m.mesh.get_aabb(); mn = mn.min(b.position); mx = mx.max(b.end)
	var s := mx - mn; var r := clampf(maxf(s.y, minf(s.x, s.z)) * .5, .009, .040)
	return {"kind":"ball","r":r,"y":clampf(s.y * .5, .006, .05),"g":it.g,"long":s.x > s.z * 1.8}

static func euler(v: Vector3, side: float) -> Quaternion:
	return Quaternion.from_euler(Vector3(deg_to_rad(v.x), deg_to_rad(v.y * side), deg_to_rad(v.z * side)))

static func contact(p: Dictionary, side: float) -> Vector3:
	## pusat benda di ruang tangan supaya permukaannya tepat menyentuh telapak
	var c: Vector3 = KIND[p.kind].c; return Vector3(c.x * side, -(p.r + .0215), c.z - maxf(0.0, .02 - p.r) * .6)

static func capsule(p: Dictionary, side: float) -> Array:
	var c := contact(p, side)
	if p.kind == "bottle": var h: float = p.get("h", .04); return [c - Vector3(h, 0, 0), c + Vector3(h, 0, 0), p.r]
	return [c, c, p.r]
