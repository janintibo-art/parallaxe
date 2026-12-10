extends RefCounted
## Logique pure d'un niveau de PARALLAXE.
## Grille logique, pièces rigides, gravité orientable, poussées en chaîne,
## projections orthogonales et historique d'annulation. Aucun rendu ici.

const FORMES := {
	"cube": [Vector3i(0, 0, 0)],
	"duo": [Vector3i(0, 0, 0), Vector3i(1, 0, 0)],
	"barre": [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(2, 0, 0)],
	"coin": [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1)],
	"L": [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(2, 0, 0), Vector3i(0, 0, 1)],
	"T": [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(2, 0, 0), Vector3i(1, 0, 1)],
	"S": [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 0, 1), Vector3i(2, 0, 1)],
}

const VUES := ["face", "cote", "dessus"]

const DIRECTIONS := {
	"bas": Vector3i(0, -1, 0),
	"haut": Vector3i(0, 1, 0),
	"est": Vector3i(1, 0, 0),
	"ouest": Vector3i(-1, 0, 0),
	"nord": Vector3i(0, 0, -1),
	"sud": Vector3i(0, 0, 1),
}

var niveau: Dictionary = {}
var taille: Vector3i = Vector3i(3, 3, 3)
var vues: Array = []
var pieces: Array = []
var cibles: Dictionary = {}
var solution: Array = []
var main_idx: int = -1
var main_pos: Vector2i = Vector2i.ZERO
var choix: int = -1
var coups: int = 0
var historique: Array = []
var gravites: Array = ["bas"]
var pivots: Array = []
var gravite_idx: int = 0


static func normaliser(cellules: Array) -> Array:
	var mn: Vector3i = Vector3i(1000, 1000, 1000)
	for c in cellules:
		var v: Vector3i = c
		mn.x = mini(mn.x, v.x)
		mn.y = mini(mn.y, v.y)
		mn.z = mini(mn.z, v.z)
	var res: Array = []
	for c in cellules:
		var w: Vector3i = c
		res.append(w - mn)
	return res


static func tourner_cellules(cellules: Array) -> Array:
	var res: Array = []
	for c in cellules:
		var v: Vector3i = c
		res.append(Vector3i(-v.z, v.y, v.x))
	return normaliser(res)


static func basculer_cellules(cellules: Array) -> Array:
	var res: Array = []
	for c in cellules:
		var v: Vector3i = c
		res.append(Vector3i(v.x, -v.z, v.y))
	return normaliser(res)


static func dimensions(cellules: Array) -> Vector3i:
	var d: Vector3i = Vector3i.ZERO
	for c in cellules:
		var v: Vector3i = c
		d.x = maxi(d.x, v.x + 1)
		d.y = maxi(d.y, v.y + 1)
		d.z = maxi(d.z, v.z + 1)
	return d


static func projeter(cellules: Array, vue: String) -> Dictionary:
	var res: Dictionary = {}
	for c in cellules:
		var v: Vector3i = c
		if vue == "face":
			res[Vector2i(v.x, v.y)] = true
		elif vue == "cote":
			res[Vector2i(v.z, v.y)] = true
		else:
			res[Vector2i(v.x, v.z)] = true
	return res


func charger(niv: Dictionary) -> void:
	niveau = niv
	taille = niv["taille"]
	vues = niv["vues"].duplicate()
	solution = niv["solution"].duplicate()
	gravites = niv.get("gravites", ["bas"]).duplicate()
	gravite_idx = 0
	pivots = niv.get("pivots", []).duplicate()
	pieces = []
	var teinte: int = 0
	for p in niv["places"]:
		var morceaux: PackedStringArray = String(p[0]).split("/")
		var cel: Array = normaliser(FORMES[morceaux[0]])
		for _r in range(int(p[2])):
			cel = tourner_cellules(cel)
		var pos_depart: Vector3i = p[1]
		var transp: String = morceaux[1] if morceaux.size() > 1 else ""
		pieces.append({"forme": morceaux[0], "cellules": cel, "pos": pos_depart, "etat": "place", "fixe": false, "teinte": teinte % 3, "transparent": transp})
		teinte += 1
	for f in niv["reserve"]:
		var morceaux_r: PackedStringArray = String(f).split("/")
		var cel_r: Array = normaliser(FORMES[morceaux_r[0]])
		var transp_r: String = morceaux_r[1] if morceaux_r.size() > 1 else ""
		pieces.append({"forme": morceaux_r[0], "cellules": cel_r, "pos": Vector3i.ZERO, "etat": "reserve", "fixe": false, "teinte": teinte % 3, "transparent": transp_r})
		teinte += 1
	for f in niv["fixes"]:
		var pos_fixe: Vector3i = f
		pieces.append({"forme": "cube", "cellules": [Vector3i.ZERO], "pos": pos_fixe, "etat": "place", "fixe": true, "teinte": 3, "transparent": ""})
	cibles = {}
	for vue in VUES:
		if niv.has("cibles"):
			var liste_cible: Dictionary = {}
			for c in niv["cibles"][vue]:
				var v2: Vector2i = c
				liste_cible[v2] = true
			cibles[vue] = liste_cible
		else:
			cibles[vue] = projeter(solution, vue)
	main_idx = -1
	main_pos = Vector2i.ZERO
	choix = -1
	coups = 0
	historique = []
	gravite()


func recommencer() -> void:
	charger(niveau)


func dedans(c: Vector3i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < taille.x and c.y < taille.y and c.z < taille.z


func occupation() -> Dictionary:
	var occ: Dictionary = {}
	for i in range(pieces.size()):
		var p: Dictionary = pieces[i]
		if p["etat"] != "place":
			continue
		var pos: Vector3i = p["pos"]
		for c in p["cellules"]:
			var v: Vector3i = c
			occ[v + pos] = i
	return occ


func cellules_occupees() -> Array:
	return occupation().keys()


func libre(cellules: Array, pos: Vector3i, ignore: Array, occ: Dictionary) -> bool:
	for c in cellules:
		var v: Vector3i = c
		var a: Vector3i = v + pos
		if not dedans(a):
			return false
		var j: int = occ.get(a, -1)
		if j != -1 and not ignore.has(j):
			return false
	return true


func direction_gravite() -> Vector3i:
	var nom: String = String(gravites[gravite_idx])
	var dir: Vector3i = DIRECTIONS[nom]
	return dir


func nom_gravite() -> String:
	return String(gravites[gravite_idx])


func _avance(pos: Vector3i, dir: Vector3i) -> int:
	return pos.x * dir.x + pos.y * dir.y + pos.z * dir.z


func _plus_bas(a: int, b: int) -> bool:
	var dir: Vector3i = direction_gravite()
	var pa: Vector3i = pieces[a]["pos"]
	var pb: Vector3i = pieces[b]["pos"]
	var va: int = _avance(pa, dir)
	var vb: int = _avance(pb, dir)
	if va == vb:
		return a < b
	return va > vb


func gravite() -> void:
	var dir_g: Vector3i = direction_gravite()
	var change: bool = true
	while change:
		change = false
		var ordre: Array = range(pieces.size())
		ordre.sort_custom(_plus_bas)
		for i in ordre:
			var p: Dictionary = pieces[i]
			if p["etat"] != "place" or p["fixe"]:
				continue
			var occ: Dictionary = occupation()
			var pos: Vector3i = p["pos"]
			var dessous: Vector3i = pos + dir_g
			if libre(p["cellules"], dessous, [i], occ):
				p["pos"] = dessous
				change = true


func _memoriser() -> void:
	var copie: Array = []
	for p in pieces:
		var d: Dictionary = p
		copie.append(d.duplicate(true))
	historique.append({"pieces": copie, "coups": coups, "main": main_idx, "main_pos": main_pos, "choix": choix, "gravite": gravite_idx})
	if historique.size() > 200:
		historique.pop_front()


func annuler() -> bool:
	if historique.is_empty():
		return false
	var s: Dictionary = historique.pop_back()
	pieces = s["pieces"]
	coups = s["coups"]
	main_idx = s["main"]
	main_pos = s["main_pos"]
	choix = s["choix"]
	gravite_idx = s["gravite"]
	return true


func _borner_main() -> void:
	if main_idx < 0:
		return
	var d: Vector3i = dimensions(pieces[main_idx]["cellules"])
	main_pos.x = clampi(main_pos.x, 0, maxi(0, taille.x - d.x))
	main_pos.y = clampi(main_pos.y, 0, maxi(0, taille.z - d.z))


func prendre(i: int) -> bool:
	if i < 0 or i >= pieces.size():
		return false
	var p: Dictionary = pieces[i]
	if p["etat"] != "reserve":
		return false
	var d: Vector3i = dimensions(p["cellules"])
	main_idx = i
	choix = -1
	main_pos = Vector2i((taille.x - d.x) / 2, (taille.z - d.z) / 2)
	_borner_main()
	return true


func prendre_suivante() -> bool:
	for i in range(pieces.size()):
		var p: Dictionary = pieces[i]
		if p["etat"] == "reserve":
			return prendre(i)
	return false


func choisir(i: int) -> bool:
	if i < 0 or i >= pieces.size():
		return false
	var p: Dictionary = pieces[i]
	if p["etat"] != "place" or p["fixe"]:
		return false
	main_idx = -1
	choix = i
	return true


func colonne(x: int, z: int) -> void:
	main_pos = Vector2i(x, z)
	_borner_main()


func deplacer_main(dx: int, dz: int) -> void:
	main_pos += Vector2i(dx, dz)
	_borner_main()


func atterrissage() -> Vector3i:
	if main_idx < 0:
		return Vector3i(-1, -1, -1)
	var cel: Array = pieces[main_idx]["cellules"]
	var pos: Vector3i = Vector3i(main_pos.x, taille.y - dimensions(cel).y, main_pos.y)
	var occ: Dictionary = occupation()
	if not libre(cel, pos, [], occ):
		return Vector3i(-1, -1, -1)
	var dir: Vector3i = direction_gravite()
	while libre(cel, pos + dir, [], occ):
		pos += dir
	return pos


func poser() -> bool:
	if main_idx < 0:
		return false
	var pos: Vector3i = atterrissage()
	if pos.y < 0:
		return false
	_memoriser()
	var p: Dictionary = pieces[main_idx]
	p["pos"] = pos
	p["etat"] = "place"
	main_idx = -1
	coups += 1
	gravite()
	return true


func tourner() -> bool:
	if main_idx >= 0:
		var m: Dictionary = pieces[main_idx]
		m["cellules"] = tourner_cellules(m["cellules"])
		_borner_main()
		return true
	if choix < 0:
		return false
	var q: Dictionary = pieces[choix]
	if q["etat"] != "place" or q["fixe"]:
		return false
	if not sur_pivot(choix):
		return false
	var n: Array = tourner_cellules(q["cellules"])
	if not libre(n, q["pos"], [choix], occupation()):
		return false
	_memoriser()
	q["cellules"] = n
	coups += 1
	gravite()
	return true


func sur_pivot(i: int) -> bool:
	if pivots.is_empty():
		return true
	var p: Dictionary = pieces[i]
	var pos: Vector3i = p["pos"]
	for c in p["cellules"]:
		var v: Vector3i = c
		if pivots.has(Vector2i(v.x + pos.x, v.z + pos.z)):
			return true
	return false


func basculer() -> bool:
	if main_idx < 0:
		return false
	var m: Dictionary = pieces[main_idx]
	m["cellules"] = basculer_cellules(m["cellules"])
	_borner_main()
	return true


func pousser(dx: int, dz: int) -> bool:
	if choix < 0:
		return false
	var p: Dictionary = pieces[choix]
	if p["etat"] != "place" or p["fixe"]:
		return false
	var occ: Dictionary = occupation()
	var dep: Vector3i = Vector3i(dx, 0, dz)
	var groupe: Array = [choix]
	var k: int = 0
	while k < groupe.size():
		var q: Dictionary = pieces[groupe[k]]
		var qpos: Vector3i = q["pos"]
		for c in q["cellules"]:
			var v: Vector3i = c
			var a: Vector3i = v + qpos + dep
			if not dedans(a):
				return false
			var j: int = occ.get(a, -1)
			if j != -1 and not groupe.has(j):
				if pieces[j]["fixe"]:
					return false
				groupe.append(j)
		k += 1
	_memoriser()
	for g in groupe:
		var r: Dictionary = pieces[g]
		var rpos: Vector3i = r["pos"]
		r["pos"] = rpos + dep
	coups += 1
	gravite()
	return true


func changer_gravite() -> bool:
	if gravites.size() < 2:
		return false
	_memoriser()
	gravite_idx = (gravite_idx + 1) % gravites.size()
	coups += 1
	gravite()
	return true


func projection_actuelle(vue: String) -> Dictionary:
	var res: Dictionary = {}
	for p in pieces:
		var d: Dictionary = p
		if d["etat"] != "place" or String(d["transparent"]) == vue:
			continue
		var pos: Vector3i = d["pos"]
		for c in d["cellules"]:
			var v: Vector3i = c
			var a: Vector3i = v + pos
			if vue == "face":
				res[Vector2i(a.x, a.y)] = true
			elif vue == "cote":
				res[Vector2i(a.z, a.y)] = true
			else:
				res[Vector2i(a.x, a.z)] = true
	return res


func vue_correcte(vue: String) -> bool:
	var a: Dictionary = projection_actuelle(vue)
	var b: Dictionary = cibles[vue]
	if a.size() != b.size():
		return false
	for cle in b.keys():
		if not a.has(cle):
			return false
	return true


func est_resolu() -> bool:
	for vue in vues:
		if not vue_correcte(String(vue)):
			return false
	return true


func executer(op: Array) -> bool:
	var nom: String = String(op[0])
	if nom == "prendre":
		return prendre(int(op[1]))
	if nom == "tourner":
		return tourner()
	if nom == "basculer":
		return basculer()
	if nom == "colonne":
		colonne(int(op[1]), int(op[2]))
		return true
	if nom == "poser":
		return poser()
	if nom == "choisir":
		return choisir(int(op[1]))
	if nom == "pousser":
		return pousser(int(op[1]), int(op[2]))
	if nom == "gravite":
		return changer_gravite()
	return false
