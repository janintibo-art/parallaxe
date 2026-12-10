extends Node3D
## Scène principale de PARALLAXE : décor, plateau, murs de projection,
## commandes VR (Meta Quest 3 via OpenXR) et PC (souris + clavier),
## sauvegarde de la progression et mode « captures » utilisé par la CI.

const Puzzle = preload("res://scripts/puzzle.gd")
const Niveaux = preload("res://scripts/niveaux.gd")
const SHADER_CUBE = preload("res://shaders/cube_neon.gdshader")

const CASE: float = 0.14
const SAUVEGARDE: String = "user://progression.cfg"
const COULEURS: Array = [Color(0.1, 0.92, 1.0), Color(0.78, 0.3, 1.0), Color(1.0, 0.68, 0.12)]
const COULEUR_OK: Color = Color(0.15, 1.0, 0.95)
const COULEUR_MANQUE: Color = Color(0.38, 0.2, 0.62)
const COULEUR_TROP: Color = Color(1.0, 0.18, 0.35)
const NOMS_VUES: Dictionary = {"face": "FACE", "cote": "CÔTÉ", "dessus": "DESSUS"}
const NOMS_GRAVITE: Dictionary = {"bas": "vers le bas", "haut": "vers le haut", "est": "vers la droite", "ouest": "vers la gauche", "nord": "vers le fond", "sud": "vers toi"}

const AIDE_PC: String = "Souris : viser · clic gauche = poser / choisir · clic droit glissé = tourner la vue · molette = zoom\nZQSD, WASD ou flèches : déplacer la pièce en main ou pousser la pièce choisie\nEspace : poser · R : tourner · T : basculer · Tab : pièce suivante · G : gravité · U ou Ctrl+Z : annuler · H : indice · F5 : recommencer · N : niveau suivant · M : musique · Échap : menu"
const AIDE_VR: String = "Gâchette droite : poser / choisir · Stick droit : déplacer / pousser\nA : tourner · B : basculer · Poignée droite : pièce suivante\nX : annuler · Y : indice · Poignée gauche : gravité · Menu : recommencer\nStick gauche : hauteur (haut/bas), niveaux (gauche/droite) · Gâchette gauche : niveau suivant\nClic du stick gauche : recentrer le plateau devant toi"

var puzzle: Puzzle = Puzzle.new()
var liste_niveaux: Array = []
var index_niveau: int = 0
var debloque: int = 0
var records: Dictionary = {}
var vr: bool = false
var resolu: bool = false
var indice: bool = false
var mode_captures: bool = false
var statut: String = ""
var statut_temps: float = 0.0
var hauteur_table: float = 0.9
var temps: float = 0.0
var centre_xz: Vector2 = Vector2.ZERO
var recentre_auto: bool = false
var dernier_survol: String = ""
var musique: AudioStreamPlayer
var rayon_mat: StandardMaterial3D

var plateau: Node3D
var noeud_sol: Node3D
var noeud_murs: Node3D
var noeud_pieces: Node3D
var pied: MeshInstance3D
var survol: MeshInstance3D
var fleche: Node3D
var info_3d: Label3D
var camera_pc: Camera3D
var camera_xr: XRCamera3D
var main_g: XRController3D
var main_d: XRController3D
var rayon: MeshInstance3D
var portail_mat: StandardMaterial3D
var portail_disque: MeshInstance3D

var murs: Dictionary = {}
var mesh_cube: BoxMesh
var mesh_case: QuadMesh
var mat_pierre: StandardMaterial3D
var mat_dalle: StandardMaterial3D
var mat_fond_mur: StandardMaterial3D
var mat_ligne: StandardMaterial3D
var mats_neon: Dictionary = {}

var orbite_lacet: float = 0.5
var orbite_tangage: float = 0.62
var orbite_distance: float = 1.25
var orbite_active: bool = false

var ui: CanvasLayer
var ui_titre: Label
var ui_compteur: Label
var ui_texte: Label
var ui_statut: Label
var ui_aide: Label
var ui_victoire: Label
var ui_menu: CenterContainer
var ui_boutons_niveaux: Array = []

var son: AudioStreamPlayer
var sons: Dictionary = {}
var boutons: Dictionary = {}
var survol_info: Dictionary = {}


# ---------------------------------------------------------------- démarrage

func _ready() -> void:
	liste_niveaux = Niveaux.liste()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var dossier_captures: String = ""
	for k in range(args.size()):
		if args[k] == "--captures" and k + 1 < args.size():
			dossier_captures = args[k + 1]
	mode_captures = dossier_captures != ""
	var xr_if: XRInterface = XRServer.find_interface("OpenXR")
	if not mode_captures and xr_if != null and xr_if.is_initialized():
		vr = true
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_creer_ressources()
	_creer_environnement()
	_creer_decor()
	_creer_plateau()
	_creer_sons()
	if vr:
		_creer_xr()
	else:
		_creer_camera_pc()
		_creer_ui()
	if not mode_captures:
		_charger_progression()
	_charger_niveau(mini(debloque, liste_niveaux.size() - 1))
	if mode_captures:
		_mode_captures(dossier_captures)
	else:
		_lancer_musique()


func _creer_ressources() -> void:
	mesh_cube = BoxMesh.new()
	mesh_cube.size = Vector3(0.94, 0.94, 0.94)
	mesh_case = QuadMesh.new()
	mesh_case.size = Vector2(0.92, 0.92)
	mat_pierre = StandardMaterial3D.new()
	mat_pierre.albedo_color = Color(0.2, 0.17, 0.27)
	mat_pierre.roughness = 0.95
	mat_dalle = StandardMaterial3D.new()
	mat_dalle.albedo_color = Color(0.3, 0.26, 0.4)
	mat_dalle.metallic = 0.3
	mat_dalle.roughness = 0.35
	mat_dalle.roughness = 0.85
	mat_fond_mur = StandardMaterial3D.new()
	mat_fond_mur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_fond_mur.albedo_color = Color(0.07, 0.05, 0.16, 0.88)
	mat_fond_mur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_fond_mur.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_ligne = StandardMaterial3D.new()
	mat_ligne.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_ligne.albedo_color = Color(0.3, 1.0, 1.0)


func _mat_neon(c: Color, eclat: float, remplissage: float) -> ShaderMaterial:
	var cle: String = "%s|%.2f|%.2f" % [c.to_html(), eclat, remplissage]
	if mats_neon.has(cle):
		return mats_neon[cle]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_CUBE
	m.set_shader_parameter("couleur", c)
	m.set_shader_parameter("eclat", eclat)
	m.set_shader_parameter("remplissage", remplissage)
	mats_neon[cle] = m
	return m


func _mat_unie(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _boite(parent: Node3D, dimensions: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = dimensions
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _creer_environnement() -> void:
	var ciel_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	ciel_mat.sky_top_color = Color(0.05, 0.04, 0.2)
	ciel_mat.sky_horizon_color = Color(1.0, 0.5, 0.42)
	ciel_mat.sky_curve = 0.12
	ciel_mat.ground_horizon_color = Color(0.85, 0.38, 0.55)
	ciel_mat.ground_bottom_color = Color(0.12, 0.06, 0.28)
	ciel_mat.ground_curve = 0.06
	ciel_mat.sun_angle_max = 25.0
	ciel_mat.sun_curve = 0.08
	var ciel: Sky = Sky.new()
	ciel.sky_material = ciel_mat
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ciel
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.15
	env.adjustment_saturation = 1.35
	if not vr:
		env.glow_enabled = true
		env.glow_intensity = 0.6
		env.glow_bloom = 0.1
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var soleil: DirectionalLight3D = DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-24.0, 150.0, 0.0)
	soleil.light_color = Color(1.0, 0.7, 0.45)
	soleil.light_energy = 1.5
	soleil.shadow_enabled = not vr
	add_child(soleil)
	var contre: DirectionalLight3D = DirectionalLight3D.new()
	contre.rotation_degrees = Vector3(-50.0, -40.0, 0.0)
	contre.light_color = Color(0.45, 0.35, 1.0)
	contre.light_energy = 0.6
	contre.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(contre)


func _creer_decor() -> void:
	var decor: Node3D = Node3D.new()
	add_child(decor)
	# Île flottante sous le joueur.
	var ile: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 2.6
	cyl.bottom_radius = 1.2
	cyl.height = 1.6
	ile.mesh = cyl
	ile.material_override = mat_pierre
	ile.position = Vector3(0.0, -0.8, -0.6)
	decor.add_child(ile)
	var anneau: MeshInstance3D = MeshInstance3D.new()
	var tore_sol: TorusMesh = TorusMesh.new()
	tore_sol.inner_radius = 2.5
	tore_sol.outer_radius = 2.56
	anneau.mesh = tore_sol
	anneau.material_override = mat_ligne
	anneau.position = Vector3(0.0, 0.01, -0.6)
	decor.add_child(anneau)
	# Ruines suspendues autour, toujours au même endroit (graine fixe).
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var mat_ruine: StandardMaterial3D = StandardMaterial3D.new()
	mat_ruine.albedo_color = Color(0.22, 0.18, 0.32)
	mat_ruine.roughness = 1.0
	for k in range(30):
		var angle: float = rng.randf_range(0.0, TAU)
		var dist: float = rng.randf_range(7.0, 26.0)
		var haut: float = rng.randf_range(2.0, 9.0)
		var larg: float = rng.randf_range(0.8, 2.6)
		var y: float = rng.randf_range(-5.0, 6.0)
		var pos: Vector3 = Vector3(cos(angle) * dist, y, sin(angle) * dist)
		var ruine: MeshInstance3D = _boite(decor, Vector3(larg, haut, larg * rng.randf_range(0.6, 1.4)), pos, mat_ruine)
		ruine.rotation.y = rng.randf_range(0.0, TAU)
		if k % 3 == 0:
			var socle: MeshInstance3D = MeshInstance3D.new()
			var sc: CylinderMesh = CylinderMesh.new()
			sc.top_radius = larg * 1.3
			sc.bottom_radius = larg * 0.4
			sc.height = 1.4
			socle.mesh = sc
			socle.material_override = mat_pierre
			socle.position = pos + Vector3(0.0, -haut * 0.5 - 0.6, 0.0)
			decor.add_child(socle)
		if k % 2 == 1:
			var bande: MeshInstance3D = _boite(decor, Vector3(larg * 1.04, 0.12, larg * 1.04), pos + Vector3(0.0, haut * 0.3, 0.0), _mat_lumineux(COULEURS[k % COULEURS.size()], 2.0))
			bande.rotation.y = ruine.rotation.y
	# Mer de nuages.
	var mat_nuage: StandardMaterial3D = StandardMaterial3D.new()
	mat_nuage.albedo_color = Color(1.0, 0.72, 0.85)
	mat_nuage.roughness = 1.0
	mat_nuage.emission_enabled = true
	mat_nuage.emission = Color(0.55, 0.25, 0.5)
	mat_nuage.emission_energy_multiplier = 0.5
	for k in range(16):
		var nuage: MeshInstance3D = MeshInstance3D.new()
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		nuage.mesh = sphere
		nuage.material_override = mat_nuage
		var a: float = rng.randf_range(0.0, TAU)
		var d: float = rng.randf_range(9.0, 30.0)
		nuage.position = Vector3(cos(a) * d, rng.randf_range(-9.0, -6.0), sin(a) * d)
		var s: float = rng.randf_range(4.0, 9.0)
		nuage.scale = Vector3(s, s * 0.25, s * 0.8)
		decor.add_child(nuage)
	# Portail circulaire, éteint tant que le niveau n'est pas résolu.
	portail_mat = StandardMaterial3D.new()
	portail_mat.albedo_color = Color(0.9, 0.7, 0.35)
	portail_mat.emission_enabled = true
	portail_mat.emission = Color(1.0, 0.72, 0.3)
	portail_mat.emission_energy_multiplier = 0.8
	var portail: Node3D = Node3D.new()
	portail.position = Vector3(2.6, 1.7, -4.6)
	portail.rotation_degrees = Vector3(0.0, -28.0, 0.0)
	decor.add_child(portail)
	var tore: TorusMesh = TorusMesh.new()
	tore.inner_radius = 1.05
	tore.outer_radius = 1.3
	var cercle: MeshInstance3D = MeshInstance3D.new()
	cercle.mesh = tore
	cercle.material_override = portail_mat
	cercle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	portail.add_child(cercle)
	var disque_mesh: CylinderMesh = CylinderMesh.new()
	disque_mesh.top_radius = 1.06
	disque_mesh.bottom_radius = 1.06
	disque_mesh.height = 0.02
	portail_disque = MeshInstance3D.new()
	portail_disque.mesh = disque_mesh
	var mat_disque: StandardMaterial3D = _mat_unie(Color(0.62, 0.4, 1.0, 0.75))
	mat_disque.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	portail_disque.material_override = mat_disque
	portail_disque.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	portail_disque.visible = false
	portail.add_child(portail_disque)
	_boite(portail, Vector3(1.4, 1.2, 0.8), Vector3(0.0, -1.9, 0.0), mat_pierre)
	_creer_ornements(decor, rng)


func _mat_lumineux(c: Color, energie: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energie
	return m


func _creer_ornements(decor: Node3D, rng: RandomNumberGenerator) -> void:
	# Obélisques à bandes lumineuses autour de l'île.
	for k in range(6):
		var angle: float = TAU * float(k) / 6.0 + 0.3
		var pos: Vector3 = Vector3(cos(angle) * 2.35, 0.0, sin(angle) * 2.35 - 0.6)
		if pos.z > 0.4:
			continue
		var couleur: Color = COULEURS[k % COULEURS.size()]
		_boite(decor, Vector3(0.22, 1.8, 0.22), pos + Vector3(0.0, 0.9, 0.0), mat_pierre)
		_boite(decor, Vector3(0.24, 0.05, 0.24), pos + Vector3(0.0, 1.5, 0.0), _mat_lumineux(couleur, 2.5))
		_boite(decor, Vector3(0.24, 0.05, 0.24), pos + Vector3(0.0, 0.5, 0.0), _mat_lumineux(couleur, 2.5))
		var cristal: MeshInstance3D = _boite(decor, Vector3(0.16, 0.16, 0.16), pos + Vector3(0.0, 2.05, 0.0), _mat_lumineux(couleur, 3.0))
		cristal.rotation = Vector3(0.6, 0.7, 0.0)
	# Cristaux flottants colorés dans le ciel.
	for k in range(40):
		var a: float = rng.randf_range(0.0, TAU)
		var d: float = rng.randf_range(4.0, 18.0)
		var taille: float = rng.randf_range(0.08, 0.35)
		var couleur_c: Color = COULEURS[k % COULEURS.size()]
		var c: MeshInstance3D = _boite(decor, Vector3(taille, taille * 1.8, taille), Vector3(cos(a) * d, rng.randf_range(0.5, 7.0), sin(a) * d), _mat_lumineux(couleur_c, 2.2))
		c.rotation = Vector3(rng.randf_range(0.0, 1.0), rng.randf_range(0.0, TAU), rng.randf_range(0.0, 1.0))
	# Chemin de dalles lumineuses vers le portail.
	for k in range(7):
		var t: float = float(k) / 6.0
		var pos_d: Vector3 = Vector3(lerpf(1.2, 2.4, t), lerpf(-0.05, -0.15, t), lerpf(-1.9, -4.2, t))
		_boite(decor, Vector3(0.5, 0.1, 0.4), pos_d, mat_pierre)
		_boite(decor, Vector3(0.52, 0.02, 0.06), pos_d + Vector3(0.0, 0.06, 0.0), mat_ligne)


func _creer_plateau() -> void:
	plateau = Node3D.new()
	plateau.scale = Vector3(CASE, CASE, CASE)
	add_child(plateau)
	noeud_sol = Node3D.new()
	plateau.add_child(noeud_sol)
	noeud_murs = Node3D.new()
	plateau.add_child(noeud_murs)
	noeud_pieces = Node3D.new()
	plateau.add_child(noeud_pieces)
	pied = MeshInstance3D.new()
	pied.mesh = BoxMesh.new()
	pied.material_override = mat_pierre
	plateau.add_child(pied)
	survol = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(1.04, 1.04, 1.04)
	survol.mesh = bm
	var mat_survol: ShaderMaterial = ShaderMaterial.new()
	mat_survol.shader = SHADER_CUBE
	mat_survol.set_shader_parameter("couleur", Color(1.0, 1.0, 1.0, 0.8))
	mat_survol.set_shader_parameter("remplissage", 0.05)
	mat_survol.set_shader_parameter("epaisseur", 0.06)
	mat_survol.set_shader_parameter("demi_taille", 0.52)
	survol.material_override = mat_survol
	survol.visible = false
	plateau.add_child(survol)
	fleche = Node3D.new()
	plateau.add_child(fleche)
	var mat_fleche: StandardMaterial3D = _mat_unie(Color(1.0, 0.74, 0.25))
	_boite(fleche, Vector3(0.14, 0.7, 0.14), Vector3(0.0, -0.1, 0.0), mat_fleche)
	var pointe: MeshInstance3D = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.3
	cone.height = 0.4
	pointe.mesh = cone
	pointe.material_override = mat_fleche
	pointe.position = Vector3(0.0, 0.45, 0.0)
	fleche.add_child(pointe)
	fleche.visible = false
	info_3d = Label3D.new()
	info_3d.pixel_size = 0.01
	info_3d.font_size = 32
	info_3d.outline_size = 10
	info_3d.width = 1100.0
	info_3d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_3d.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	info_3d.modulate = Color(0.92, 0.95, 1.0)
	info_3d.outline_modulate = Color(0.1, 0.06, 0.2)
	info_3d.visible = vr
	plateau.add_child(info_3d)


func _creer_camera_pc() -> void:
	camera_pc = Camera3D.new()
	camera_pc.fov = 60.0
	camera_pc.near = 0.02
	add_child(camera_pc)
	camera_pc.current = true


func _creer_xr() -> void:
	var origine: XROrigin3D = XROrigin3D.new()
	add_child(origine)
	camera_xr = XRCamera3D.new()
	origine.add_child(camera_xr)
	camera_xr.current = true
	main_g = XRController3D.new()
	main_g.tracker = &"left_hand"
	origine.add_child(main_g)
	main_d = XRController3D.new()
	main_d.tracker = &"right_hand"
	origine.add_child(main_d)
	_creer_gant(main_g, COULEURS[1], 1.0)
	_creer_gant(main_d, COULEURS[0], -1.0)
	rayon = MeshInstance3D.new()
	var rm: BoxMesh = BoxMesh.new()
	rm.size = Vector3(0.003, 0.003, 1.0)
	rayon.mesh = rm
	rayon_mat = _mat_unie(Color(0.45, 0.95, 1.0))
	rayon.material_override = rayon_mat
	main_d.add_child(rayon)


func _creer_gant(ctrl: XRController3D, couleur: Color, cote: float) -> void:
	var gant: StandardMaterial3D = StandardMaterial3D.new()
	gant.albedo_color = Color(0.1, 0.09, 0.15)
	gant.metallic = 0.4
	gant.roughness = 0.4
	var lumiere: StandardMaterial3D = _mat_lumineux(couleur, 2.5)
	_boite(ctrl, Vector3(0.07, 0.026, 0.08), Vector3(0.0, 0.0, 0.03), gant)
	for i in range(4):
		var x: float = -0.026 + float(i) * 0.0175
		var long_doigt: float = 0.05 if i == 1 or i == 2 else 0.042
		_boite(ctrl, Vector3(0.015, 0.018, long_doigt), Vector3(x, 0.0, -0.01 - long_doigt * 0.5), gant)
		_boite(ctrl, Vector3(0.016, 0.004, 0.006), Vector3(x, 0.01, -0.012 - long_doigt), lumiere)
	var pouce: MeshInstance3D = _boite(ctrl, Vector3(0.017, 0.019, 0.045), Vector3(cote * 0.042, -0.004, 0.012), gant)
	pouce.rotation.y = cote * 0.6
	_boite(ctrl, Vector3(0.072, 0.006, 0.012), Vector3(0.0, 0.015, 0.05), lumiere)
	_boite(ctrl, Vector3(0.066, 0.04, 0.014), Vector3(0.0, 0.0, 0.08), gant)
	_boite(ctrl, Vector3(0.068, 0.042, 0.004), Vector3(0.0, 0.0, 0.09), lumiere)


func _creer_sons() -> void:
	son = AudioStreamPlayer.new()
	add_child(son)
	sons["clic"] = _ton([880.0], 0.05, 0.25)
	sons["pose"] = _ton([220.0, 330.0], 0.16, 0.5)
	sons["pousse"] = _ton([300.0, 260.0], 0.14, 0.45)
	sons["refus"] = _ton([140.0, 118.0], 0.2, 0.45)
	sons["gravite"] = _ton([520.0, 440.0, 349.23, 261.63], 0.45, 0.4)
	sons["survol"] = _ton([1320.0], 0.025, 0.08)
	sons["victoire"] = _ton([523.25, 659.25, 783.99, 1046.5], 0.8, 0.4)


func _ton(frequences: Array, duree: float, volume: float) -> AudioStreamWAV:
	var freq_ech: int = 22050
	var n: int = int(duree * freq_ech)
	var donnees: PackedByteArray = PackedByteArray()
	donnees.resize(n * 2)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var seg: int = mini(int(t * frequences.size()), frequences.size() - 1)
		var f: float = frequences[seg]
		phase += TAU * f / float(freq_ech)
		var enveloppe: float = minf(1.0, t * 40.0) * pow(1.0 - t, 1.5)
		var valeur: float = (sin(phase) + 0.3 * sin(phase * 2.0)) * enveloppe * volume
		donnees.encode_s16(i * 2, int(clampf(valeur, -1.0, 1.0) * 32000.0))
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = freq_ech
	w.stereo = false
	w.data = donnees
	return w


func _jouer(nom: String) -> void:
	if mode_captures or not sons.has(nom):
		return
	son.stream = sons[nom]
	son.play()


func _vibrer(force: float, duree: float) -> void:
	if vr and main_d != null:
		main_d.trigger_haptic_pulse("haptic", 0.0, force, duree, 0.0)


# ---------------------------------------------------------------- interface PC

func _label(taille: int, pos: Vector2) -> Label:
	var l: Label = Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.16))
	ui.add_child(l)
	return l


func _creer_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var bandeau_haut: ColorRect = ColorRect.new()
	bandeau_haut.color = Color(0.03, 0.02, 0.1, 0.55)
	bandeau_haut.anchor_right = 1.0
	bandeau_haut.offset_bottom = 118.0
	bandeau_haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bandeau_haut)
	var bandeau_bas: ColorRect = ColorRect.new()
	bandeau_bas.color = Color(0.03, 0.02, 0.1, 0.55)
	bandeau_bas.anchor_top = 1.0
	bandeau_bas.anchor_right = 1.0
	bandeau_bas.anchor_bottom = 1.0
	bandeau_bas.offset_top = -80.0
	bandeau_bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bandeau_bas)
	ui_titre = _label(26, Vector2(18.0, 10.0))
	ui_compteur = _label(18, Vector2(18.0, 48.0))
	ui_texte = _label(18, Vector2(18.0, 76.0))
	ui_texte.custom_minimum_size = Vector2(720.0, 0.0)
	ui_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui_statut = _label(18, Vector2(18.0, 150.0))
	ui_statut.modulate = Color(1.0, 0.85, 0.45)
	ui_aide = _label(14, Vector2.ZERO)
	ui_aide.text = AIDE_PC
	ui_aide.anchor_top = 1.0
	ui_aide.anchor_bottom = 1.0
	ui_aide.offset_left = 18.0
	ui_aide.offset_right = 1260.0
	ui_aide.offset_top = -74.0
	ui_aide.offset_bottom = -8.0
	ui_aide.modulate = Color(0.9, 0.9, 1.0, 0.85)
	ui_victoire = _label(34, Vector2.ZERO)
	ui_victoire.anchor_left = 0.5
	ui_victoire.anchor_right = 0.5
	ui_victoire.anchor_top = 0.3
	ui_victoire.anchor_bottom = 0.3
	ui_victoire.offset_left = -480.0
	ui_victoire.offset_right = 480.0
	ui_victoire.offset_top = -50.0
	ui_victoire.offset_bottom = 50.0
	ui_victoire.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_victoire.modulate = Color(1.0, 0.82, 0.4)
	ui_victoire.visible = false
	ui_menu = CenterContainer.new()
	ui_menu.anchor_right = 1.0
	ui_menu.anchor_bottom = 1.0
	ui.add_child(ui_menu)
	var panneau: PanelContainer = PanelContainer.new()
	ui_menu.add_child(panneau)
	var marge: MarginContainer = MarginContainer.new()
	marge.add_theme_constant_override("margin_left", 24)
	marge.add_theme_constant_override("margin_right", 24)
	marge.add_theme_constant_override("margin_top", 18)
	marge.add_theme_constant_override("margin_bottom", 18)
	panneau.add_child(marge)
	var boite: VBoxContainer = VBoxContainer.new()
	boite.add_theme_constant_override("separation", 6)
	marge.add_child(boite)
	var titre: Label = Label.new()
	titre.text = "PARALLAXE — Les architectes de l'ombre"
	titre.add_theme_font_size_override("font_size", 24)
	boite.add_child(titre)
	var colonnes: HBoxContainer = HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 18)
	boite.add_child(colonnes)
	var colonne_univers: VBoxContainer = null
	var univers_courant: String = ""
	for n in range(liste_niveaux.size()):
		var univers: String = String(liste_niveaux[n]["univers"])
		if univers != univers_courant or colonne_univers == null:
			univers_courant = univers
			colonne_univers = VBoxContainer.new()
			colonne_univers.add_theme_constant_override("separation", 4)
			colonnes.add_child(colonne_univers)
			var sous_titre: Label = Label.new()
			sous_titre.text = "Univers : " + univers
			sous_titre.modulate = Color(1.0, 0.82, 0.45)
			colonne_univers.add_child(sous_titre)
		var b: Button = Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(_choisir_niveau_menu.bind(n))
		colonne_univers.add_child(b)
		ui_boutons_niveaux.append(b)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	boite.add_child(actions)
	var b_reprendre: Button = Button.new()
	b_reprendre.text = "Reprendre"
	b_reprendre.pressed.connect(_basculer_menu)
	actions.add_child(b_reprendre)
	var b_recommencer: Button = Button.new()
	b_recommencer.text = "Recommencer le niveau"
	b_recommencer.pressed.connect(_recommencer_menu)
	actions.add_child(b_recommencer)
	var b_quitter: Button = Button.new()
	b_quitter.text = "Quitter"
	b_quitter.pressed.connect(_quitter)
	actions.add_child(b_quitter)
	ui_menu.visible = false


func _maj_menu() -> void:
	for n in range(ui_boutons_niveaux.size()):
		var b: Button = ui_boutons_niveaux[n]
		var niv: Dictionary = liste_niveaux[n]
		var texte: String = "%d. %s" % [n + 1, String(niv["nom"])]
		var cle: String = str(n)
		if records.has(cle):
			texte += "  · %d" % int(records[cle])
		b.text = texte
		b.disabled = n > debloque


func _basculer_menu() -> void:
	if ui_menu == null:
		return
	ui_menu.visible = not ui_menu.visible
	if ui_menu.visible:
		_maj_menu()


func _choisir_niveau_menu(n: int) -> void:
	ui_menu.visible = false
	_charger_niveau(n)


func _recommencer_menu() -> void:
	ui_menu.visible = false
	cmd_recommencer()


func _quitter() -> void:
	get_tree().quit()


# ---------------------------------------------------------------- niveaux

func _charger_niveau(n: int) -> void:
	index_niveau = clampi(n, 0, liste_niveaux.size() - 1)
	puzzle.charger(liste_niveaux[index_niveau])
	resolu = false
	indice = false
	statut = ""
	statut_temps = 0.0
	_construire_plateau_niveau()
	_placer_plateau()
	_portail(false)
	puzzle.prendre_suivante()
	_rafraichir()
	_placer_camera_pc()


func _construire_plateau_niveau() -> void:
	for enfant in noeud_sol.get_children():
		noeud_sol.remove_child(enfant)
		enfant.queue_free()
	for enfant in noeud_murs.get_children():
		noeud_murs.remove_child(enfant)
		enfant.queue_free()
	murs = {}
	var t: Vector3i = puzzle.taille
	for x in range(t.x):
		for z in range(t.z):
			_boite(noeud_sol, Vector3(0.96, 0.2, 0.96), Vector3(x + 0.5, -0.1, z + 0.5), mat_dalle)
	var x_min: float = -1.4
	var x_max: float = 2.0 * t.x + 1.6
	var z_min: float = -1.4
	var z_max: float = t.z + 2.0
	var centre: Vector3 = Vector3((x_min + x_max) * 0.5, -0.5, (z_min + z_max) * 0.5)
	_boite(noeud_sol, Vector3(x_max - x_min, 0.6, z_max - z_min), centre, mat_pierre)
	_boite(noeud_sol, Vector3(x_max - x_min, 0.08, 0.08), Vector3(centre.x, -0.22, z_max), mat_ligne)
	var mat_plaque: StandardMaterial3D = _mat_lumineux(Color(1.0, 0.7, 0.15), 2.2)
	for pv in puzzle.pivots:
		var pp: Vector2i = pv
		_boite(noeud_sol, Vector3(0.8, 0.03, 0.1), Vector3(pp.x + 0.5, 0.0, pp.y + 0.15), mat_plaque)
		_boite(noeud_sol, Vector3(0.8, 0.03, 0.1), Vector3(pp.x + 0.5, 0.0, pp.y + 0.85), mat_plaque)
		_boite(noeud_sol, Vector3(0.1, 0.03, 0.8), Vector3(pp.x + 0.15, 0.0, pp.y + 0.5), mat_plaque)
		_boite(noeud_sol, Vector3(0.1, 0.03, 0.8), Vector3(pp.x + 0.85, 0.0, pp.y + 0.5), mat_plaque)
		_boite(noeud_sol, Vector3(0.3, 0.03, 0.3), Vector3(pp.x + 0.5, 0.0, pp.y + 0.5), mat_plaque)
	var mat_bord: StandardMaterial3D = _mat_lumineux(Color(0.7, 0.35, 1.0), 2.0)
	_boite(noeud_sol, Vector3(t.x + 0.1, 0.05, 0.05), Vector3(t.x * 0.5, 0.0, 0.0), mat_bord)
	_boite(noeud_sol, Vector3(t.x + 0.1, 0.05, 0.05), Vector3(t.x * 0.5, 0.0, float(t.z)), mat_bord)
	_boite(noeud_sol, Vector3(0.05, 0.05, t.z + 0.1), Vector3(0.0, 0.0, t.z * 0.5), mat_bord)
	_boite(noeud_sol, Vector3(0.05, 0.05, t.z + 0.1), Vector3(float(t.x), 0.0, t.z * 0.5), mat_bord)
	_creer_mur("face", t.x, t.y, Vector3(0.0, 0.0, -0.8), Vector3.ZERO, 1.0)
	_creer_mur("cote", t.z, t.y, Vector3(-0.8, 0.0, 0.0), Vector3(0.0, -90.0, 0.0), -1.0)
	_creer_mur("dessus", t.x, t.z, Vector3(t.x + 1.0, -0.1, 0.0), Vector3(90.0, 0.0, 0.0), -1.0)
	info_3d.position = Vector3(t.x * 0.5, t.y + 3.2, -0.8)
	fleche.position = Vector3(-1.0, t.y + 0.8, t.z + 0.6)


func _creer_mur(vue: String, largeur: int, hauteur: int, pos: Vector3, rot: Vector3, sens: float) -> void:
	var racine: Node3D = Node3D.new()
	racine.position = pos
	racine.rotation_degrees = rot
	noeud_murs.add_child(racine)
	var fond: MeshInstance3D = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(largeur + 0.5, hauteur + 0.5)
	fond.mesh = qm
	fond.material_override = mat_fond_mur
	fond.position = Vector3(largeur * 0.5, hauteur * 0.5, -0.03 * sens)
	racine.add_child(fond)
	var l: float = largeur + 0.6
	var h: float = hauteur + 0.6
	_boite(racine, Vector3(l, 0.06, 0.06), Vector3(largeur * 0.5, -0.3, 0.0), mat_ligne)
	_boite(racine, Vector3(l, 0.06, 0.06), Vector3(largeur * 0.5, hauteur + 0.3, 0.0), mat_ligne)
	_boite(racine, Vector3(0.06, h, 0.06), Vector3(-0.3, hauteur * 0.5, 0.0), mat_ligne)
	_boite(racine, Vector3(0.06, h, 0.06), Vector3(largeur + 0.3, hauteur * 0.5, 0.0), mat_ligne)
	var cases: Dictionary = {}
	for u in range(largeur):
		for v in range(hauteur):
			var mi: MeshInstance3D = MeshInstance3D.new()
			mi.mesh = mesh_case
			mi.material_override = _mat_unie(COULEUR_MANQUE)
			mi.position = Vector3(u + 0.5, v + 0.5, 0.0)
			racine.add_child(mi)
			cases[Vector2i(u, v)] = mi
	var titre: Label3D = Label3D.new()
	titre.pixel_size = 0.012
	titre.font_size = 40
	titre.outline_size = 10
	titre.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	titre.outline_modulate = Color(0.1, 0.06, 0.2)
	var pos_titre: Vector3 = Vector3(largeur * 0.5, hauteur + 0.9, 0.0)
	if vue == "dessus":
		pos_titre = Vector3(largeur * 0.5, hauteur + 0.6, -1.0)
	titre.position = racine.transform * pos_titre
	noeud_murs.add_child(titre)
	murs[vue] = {"racine": racine, "cases": cases, "titre": titre}


func _placer_plateau() -> void:
	var t: Vector3i = puzzle.taille
	plateau.position = Vector3(centre_xz.x - t.x * CASE * 0.5, hauteur_table, centre_xz.y - 0.45 - t.z * CASE)
	var hauteur_pied: float = maxf(0.2, hauteur_table / CASE - 0.8)
	var bm: BoxMesh = pied.mesh as BoxMesh
	bm.size = Vector3(t.x + 1.0, hauteur_pied, t.z * 0.7)
	pied.position = Vector3(t.x * 0.5, -0.8 - hauteur_pied * 0.5, t.z * 0.5)


func _portail(actif: bool) -> void:
	if portail_mat == null:
		return
	portail_mat.emission_energy_multiplier = 3.0 if actif else 0.8
	portail_disque.visible = actif


# ---------------------------------------------------------------- affichage

func _maj_fleche() -> void:
	fleche.visible = puzzle.gravites.size() > 1
	var dir: Vector3i = puzzle.direction_gravite()
	var rot: Vector3 = Vector3(180.0, 0.0, 0.0)
	if dir == Vector3i(0, 1, 0):
		rot = Vector3.ZERO
	elif dir == Vector3i(1, 0, 0):
		rot = Vector3(0.0, 0.0, -90.0)
	elif dir == Vector3i(-1, 0, 0):
		rot = Vector3(0.0, 0.0, 90.0)
	elif dir == Vector3i(0, 0, -1):
		rot = Vector3(-90.0, 0.0, 0.0)
	elif dir == Vector3i(0, 0, 1):
		rot = Vector3(90.0, 0.0, 0.0)
	fleche.rotation_degrees = rot


func _rafraichir() -> void:
	_maj_fleche()
	_maj_pieces()
	_maj_murs()
	var etait: bool = resolu
	resolu = puzzle.est_resolu()
	if resolu and not etait:
		_victoire()
	elif etait and not resolu:
		_portail(false)
	_maj_ui()


func _ajouter_bloc(cellules: Array, origine: Vector3, mat: Material, echelle: float) -> void:
	for c in cellules:
		var v: Vector3i = c
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = mesh_cube
		mi.material_override = mat
		mi.position = origine + (Vector3(v) + Vector3(0.5, 0.5, 0.5)) * echelle
		mi.scale = Vector3(echelle, echelle, echelle)
		noeud_pieces.add_child(mi)


func _maj_pieces() -> void:
	for enfant in noeud_pieces.get_children():
		noeud_pieces.remove_child(enfant)
		enfant.queue_free()
	var t: Vector3i = puzzle.taille
	var rang_reserve: float = 0.0
	for i in range(puzzle.pieces.size()):
		var p: Dictionary = puzzle.pieces[i]
		var cel: Array = p["cellules"]
		var mat: Material = mat_pierre
		if not p["fixe"]:
			var couleur: Color = COULEURS[int(p["teinte"]) % COULEURS.size()]
			var eclat: float = 1.0
			if i == puzzle.choix or i == puzzle.main_idx:
				eclat = 1.7
			mat = _mat_neon(couleur, eclat, 0.3)
		var verre: String = String(p.get("transparent", ""))
		if verre != "":
			mat = _mat_neon(Color(0.86, 0.96, 1.0, 0.9), 1.2 if i == puzzle.choix or i == puzzle.main_idx else 0.85, 0.1)
		if p["etat"] == "place":
			var pos: Vector3i = p["pos"]
			_ajouter_bloc(cel, Vector3(pos), mat, 1.0)
			if verre != "":
				_ajouter_embleme(cel, Vector3(pos), verre)
		elif i == puzzle.main_idx:
			var haut: Vector3 = Vector3(puzzle.main_pos.x, t.y + 0.4, puzzle.main_pos.y)
			_ajouter_bloc(cel, haut, mat, 1.0)
			if verre != "":
				_ajouter_embleme(cel, haut, verre)
			var sol: Vector3i = puzzle.atterrissage()
			if sol.y >= 0:
				_ajouter_bloc(cel, Vector3(sol), _mat_neon(Color(1.0, 1.0, 1.0, 0.5), 1.0, 0.12), 1.0)
		else:
			var dims: Vector3i = Puzzle.dimensions(cel)
			_ajouter_bloc(cel, Vector3(rang_reserve, -0.2, t.z + 0.9), mat, 0.5)
			rang_reserve += dims.x * 0.5 + 0.6
	if indice:
		for c in puzzle.solution:
			var s: Vector3i = c
			_ajouter_bloc([Vector3i.ZERO], Vector3(s), _mat_neon(Color(1.0, 0.8, 0.3, 0.55), 1.0, 0.08), 1.0)


func _ajouter_embleme(cellules: Array, origine: Vector3, vue: String) -> void:
	var d: Vector3i = Puzzle.dimensions(cellules)
	var e: Label3D = Label3D.new()
	e.text = "verre : sans " + String(NOMS_VUES.get(vue, vue))
	e.pixel_size = 0.008
	e.font_size = 36
	e.outline_size = 10
	e.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	e.no_depth_test = true
	e.modulate = Color(0.85, 0.97, 1.0)
	e.outline_modulate = Color(0.1, 0.05, 0.25)
	e.position = origine + Vector3(d.x * 0.5, d.y + 0.35, d.z * 0.5)
	noeud_pieces.add_child(e)


func _maj_murs() -> void:
	for vue in murs.keys():
		var donnees: Dictionary = murs[vue]
		var racine: Node3D = donnees["racine"]
		var active: bool = puzzle.vues.has(vue)
		racine.visible = active
		var etiquette: Label3D = donnees["titre"]
		etiquette.visible = active
		if not active:
			continue
		var cible: Dictionary = puzzle.cibles[vue]
		var actuel: Dictionary = puzzle.projection_actuelle(String(vue))
		var cases: Dictionary = donnees["cases"]
		for cle in cases.keys():
			var mi: MeshInstance3D = cases[cle]
			var m: StandardMaterial3D = mi.material_override as StandardMaterial3D
			var dans_cible: bool = cible.has(cle)
			var dans_actuel: bool = actuel.has(cle)
			mi.visible = dans_cible or dans_actuel
			if dans_cible and dans_actuel:
				m.albedo_color = COULEUR_OK
			elif dans_cible:
				m.albedo_color = COULEUR_MANQUE
			else:
				m.albedo_color = COULEUR_TROP
		var titre: Label3D = donnees["titre"]
		var ok: bool = puzzle.vue_correcte(String(vue))
		titre.text = String(NOMS_VUES[vue]) + ("  OK" if ok else "")
		titre.modulate = COULEUR_OK if ok else Color(1.0, 0.8, 0.45)


func _statut(texte: String) -> void:
	statut = texte
	statut_temps = 3.5


func _maj_ui() -> void:
	var niv: Dictionary = liste_niveaux[index_niveau]
	var titre: String = "%s · niveau %d/%d : %s" % [String(niv["univers"]), index_niveau + 1, liste_niveaux.size(), String(niv["nom"])]
	var compteur: String = "Coups : %d    Solution la plus courte : %d" % [puzzle.coups, int(niv["record"])]
	var cle: String = str(index_niveau)
	if records.has(cle):
		compteur += "    Ton meilleur : %d" % int(records[cle])
	compteur += "    Étoiles : %d/%d" % [_etoiles(), liste_niveaux.size()]
	if puzzle.gravites.size() > 1:
		compteur += "    Gravité : %s" % String(NOMS_GRAVITE[puzzle.nom_gravite()])
	var texte: String = String(niv["texte"])
	var victoire: String = ""
	if resolu:
		var etoile: String = "  Solution parfaite : une étoile !" if puzzle.coups <= int(niv["record"]) else ""
		if index_niveau + 1 >= liste_niveaux.size():
			victoire = "Le dernier portail brille : les architectes de l'ombre renaissent !\nÉtoiles : %d / %d" % [_etoiles(), liste_niveaux.size()]
		elif String(liste_niveaux[index_niveau + 1]["univers"]) != String(niv["univers"]):
			victoire = "Univers %s terminé !%s" % [String(niv["univers"]), etoile]
		else:
			victoire = "Portail rallumé en %d coups !%s" % [puzzle.coups, etoile]
	if ui != null:
		ui_titre.text = titre
		ui_compteur.text = compteur
		ui_texte.text = texte
		ui_statut.text = statut
		ui_victoire.visible = resolu
		if resolu:
			ui_victoire.text = victoire + ("\nN ou Espace : niveau suivant" if index_niveau + 1 < liste_niveaux.size() else "")
	if info_3d != null and vr:
		var lignes: PackedStringArray = PackedStringArray([titre, compteur, texte])
		if resolu:
			lignes.append(victoire + "  Gâchette gauche : niveau suivant")
		if statut != "":
			lignes.append(statut)
		lignes.append("")
		lignes.append(AIDE_VR)
		info_3d.text = "\n".join(lignes)


func _etoiles() -> int:
	var total: int = 0
	for n in range(liste_niveaux.size()):
		var cle: String = str(n)
		if records.has(cle) and int(records[cle]) <= int(liste_niveaux[n]["record"]):
			total += 1
	return total


func _victoire() -> void:
	_portail(true)
	_jouer("victoire")
	_vibrer(0.8, 0.3)
	if mode_captures:
		return
	debloque = maxi(debloque, mini(index_niveau + 1, liste_niveaux.size() - 1))
	var cle: String = str(index_niveau)
	if not records.has(cle) or puzzle.coups < int(records[cle]):
		records[cle] = puzzle.coups
	_sauver()


func _sauver() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("progression", "debloque", debloque)
	cfg.set_value("progression", "records", records)
	cfg.save(SAUVEGARDE)


func _charger_progression() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SAUVEGARDE) != OK:
		return
	debloque = clampi(int(cfg.get_value("progression", "debloque", 0)), 0, liste_niveaux.size() - 1)
	var r: Variant = cfg.get_value("progression", "records", {})
	if r is Dictionary:
		records = r


# ---------------------------------------------------------------- commandes communes

func _apres_action(ok: bool, son_ok: String, refus: String) -> void:
	if ok:
		_jouer(son_ok)
		_vibrer(0.35, 0.06)
	else:
		_jouer("refus")
		_vibrer(0.15, 0.12)
		_statut(refus)
	_rafraichir()


func _direction_relative(ix: int, iy: int, cam: Node3D) -> Vector2i:
	var avant: Vector3 = -cam.global_transform.basis.z
	var fwd: Vector2i = Vector2i(0, -1)
	if absf(avant.x) > absf(avant.z):
		fwd = Vector2i(1 if avant.x > 0.0 else -1, 0)
	else:
		fwd = Vector2i(0, 1 if avant.z > 0.0 else -1)
	var droite: Vector2i = Vector2i(-fwd.y, fwd.x)
	return fwd * iy + droite * ix


func cmd_direction(ix: int, iy: int, cam: Node3D) -> void:
	if resolu or cam == null:
		return
	var d: Vector2i = _direction_relative(ix, iy, cam)
	if puzzle.main_idx >= 0:
		puzzle.deplacer_main(d.x, d.y)
		_jouer("clic")
		_rafraichir()
	elif puzzle.choix >= 0:
		_apres_action(puzzle.pousser(d.x, d.y), "pousse", "Poussée impossible : le bord ou un bloc ancré bloque.")
	else:
		_statut("Choisis d'abord une pièce (clic, gâchette, Tab ou poignée).")
		_rafraichir()


func cmd_poser() -> void:
	if resolu or puzzle.main_idx < 0:
		return
	var ok: bool = puzzle.poser()
	if ok and not puzzle.est_resolu():
		puzzle.prendre_suivante()
	_apres_action(ok, "pose", "Impossible de poser ici : la colonne est trop pleine.")


func cmd_tourner() -> void:
	if resolu:
		return
	if puzzle.main_idx < 0 and puzzle.choix < 0:
		_statut("Choisis d'abord une pièce.")
		_rafraichir()
		return
	if puzzle.main_idx < 0 and not puzzle.sur_pivot(puzzle.choix):
		_apres_action(false, "clic", "Ici, une pièce posée ne tourne que sur une plaque dorée.")
		return
	_apres_action(puzzle.tourner(), "clic", "Pas la place de tourner cette pièce ici.")


func cmd_basculer() -> void:
	if resolu:
		return
	if puzzle.main_idx < 0:
		_statut("Seule une pièce en main peut basculer.")
		_rafraichir()
		return
	_apres_action(puzzle.basculer(), "clic", "")


func cmd_recentrer() -> void:
	if camera_xr == null:
		return
	var tete: Vector3 = camera_xr.global_position
	if tete.y < 0.3:
		return
	centre_xz = Vector2(tete.x, tete.z)
	hauteur_table = clampf(tete.y - 0.55, 0.5, 1.4)
	_placer_plateau()
	_statut("Plateau recentré devant toi.")
	_maj_ui()


func cmd_musique() -> void:
	if musique == null:
		return
	if musique.playing:
		musique.stop()
		_statut("Musique coupée (M pour la remettre).")
	else:
		musique.play()
		_statut("Musique activée.")
	_maj_ui()


func _lancer_musique() -> void:
	await get_tree().create_timer(0.4).timeout
	musique = AudioStreamPlayer.new()
	musique.stream = _musique_ambiante()
	musique.volume_db = -13.0
	add_child(musique)
	musique.play()


func _musique_ambiante() -> AudioStreamWAV:
	var freq_ech: int = 8000
	var accords: Array = [[220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [196.0, 246.94, 293.66], [164.81, 207.65, 246.94]]
	var duree_accord: float = 4.0
	var n_accord: int = int(duree_accord * freq_ech)
	var n: int = n_accord * accords.size()
	var donnees: PackedByteArray = PackedByteArray()
	donnees.resize(n * 2)
	var pas: float = duree_accord / 8.0
	for k in range(accords.size()):
		var notes: Array = accords[k]
		var f0: float = notes[0]
		var f1: float = notes[1]
		var f2: float = notes[2]
		for j in range(n_accord):
			var t: float = float(j) / float(freq_ech)
			var enveloppe: float = sin(PI * float(j) / float(n_accord))
			var v: float = (sin(TAU * f0 * t) + sin(TAU * f1 * t) + sin(TAU * f2 * t) + 0.6 * sin(TAU * f0 * 0.5 * t)) * enveloppe * 0.13
			var idx: int = int(t / pas)
			var tp: float = t - float(idx) * pas
			var note: float = float(notes[idx % 3]) * 2.0
			v += sin(TAU * note * t) * exp(-tp * 5.0) * 0.14
			donnees.encode_s16((k * n_accord + j) * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = freq_ech
	w.stereo = false
	w.data = donnees
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


func cmd_gravite() -> void:
	if resolu:
		return
	if puzzle.gravites.size() < 2:
		_statut("La gravité ne peut pas changer dans ce niveau.")
		_rafraichir()
		return
	var ok: bool = puzzle.changer_gravite()
	if ok and puzzle.main_idx < 0 and not puzzle.est_resolu():
		puzzle.prendre_suivante()
	_apres_action(ok, "gravite", "")


func cmd_suivant() -> void:
	if resolu:
		return
	var candidats: Array = []
	for i in range(puzzle.pieces.size()):
		var p: Dictionary = puzzle.pieces[i]
		if p["etat"] == "reserve":
			candidats.append(i)
	for i in range(puzzle.pieces.size()):
		var q: Dictionary = puzzle.pieces[i]
		if q["etat"] == "place" and not q["fixe"]:
			candidats.append(i)
	if candidats.is_empty():
		return
	var actuel: int = puzzle.main_idx if puzzle.main_idx >= 0 else puzzle.choix
	var k: int = candidats.find(actuel)
	var suivant: int = candidats[(k + 1) % candidats.size()]
	var r: Dictionary = puzzle.pieces[suivant]
	if r["etat"] == "reserve":
		puzzle.prendre(suivant)
	else:
		puzzle.choisir(suivant)
	_jouer("clic")
	_vibrer(0.2, 0.03)
	_rafraichir()


func cmd_clic() -> void:
	if resolu:
		return
	if puzzle.main_idx >= 0:
		if survol_info.has("colonne"):
			var col: Vector2i = survol_info["colonne"]
			puzzle.colonne(col.x, col.y)
			cmd_poser()
		return
	if survol_info.has("piece"):
		var i: int = survol_info["piece"]
		if puzzle.choisir(i):
			_jouer("clic")
			_vibrer(0.25, 0.04)
		else:
			_statut("Ce bloc de pierre est ancré : il ne bouge pas.")
		_rafraichir()


func cmd_annuler() -> void:
	if puzzle.annuler():
		_jouer("clic")
		_rafraichir()
	else:
		_statut("Rien à annuler.")
		_rafraichir()


func cmd_indice() -> void:
	indice = not indice
	_statut("Indice : la silhouette dorée montre une solution possible." if indice else "Indice masqué.")
	_rafraichir()


func cmd_recommencer() -> void:
	_charger_niveau(index_niveau)


func cmd_niveau(delta: int) -> void:
	var cible: int = index_niveau + delta
	if cible < 0 or cible >= liste_niveaux.size():
		return
	if cible > debloque:
		_statut("Ce niveau est encore verrouillé : résous d'abord celui-ci.")
		_rafraichir()
		return
	_charger_niveau(cible)


func cmd_niveau_suivant() -> void:
	if resolu and index_niveau + 1 < liste_niveaux.size():
		_charger_niveau(index_niveau + 1)


# ---------------------------------------------------------------- visée

func _rayon_boite(o: Vector3, d: Vector3, mn: Vector3, mx: Vector3) -> float:
	var tmin: float = -INF
	var tmax: float = INF
	for axe in range(3):
		var oa: float = o[axe]
		var da: float = d[axe]
		var a0: float = mn[axe]
		var a1: float = mx[axe]
		if absf(da) < 0.000001:
			if oa < a0 or oa > a1:
				return -1.0
		else:
			var t1: float = (a0 - oa) / da
			var t2: float = (a1 - oa) / da
			if t1 > t2:
				var tmp: float = t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return -1.0
	if tmax < 0.0:
		return -1.0
	if tmin >= 0.0:
		return tmin
	return tmax


func _lancer_rayon(o: Vector3, d: Vector3) -> Dictionary:
	var meilleur: float = INF
	var res: Dictionary = {}
	var occ: Dictionary = puzzle.occupation()
	for cle in occ.keys():
		var c: Vector3i = cle
		var t: float = _rayon_boite(o, d, Vector3(c), Vector3(c) + Vector3.ONE)
		if t >= 0.0 and t < meilleur:
			meilleur = t
			res = {"cellule": c, "piece": int(occ[cle]), "colonne": Vector2i(c.x, c.z)}
	if absf(d.y) > 0.0001:
		var t_sol: float = -o.y / d.y
		if t_sol > 0.0 and t_sol < meilleur:
			var p: Vector3 = o + d * t_sol
			if p.x >= 0.0 and p.z >= 0.0 and p.x < float(puzzle.taille.x) and p.z < float(puzzle.taille.z):
				res = {"colonne": Vector2i(int(floor(p.x)), int(floor(p.z)))}
	return res


func _maj_visee(origine_monde: Vector3, dir_monde: Vector3) -> void:
	var inv: Transform3D = plateau.global_transform.affine_inverse()
	var o: Vector3 = inv * origine_monde
	var d: Vector3 = (inv.basis * dir_monde).normalized()
	survol_info = _lancer_rayon(o, d)
	if survol_info.has("cellule"):
		var c: Vector3i = survol_info["cellule"]
		survol.position = Vector3(c) + Vector3(0.5, 0.5, 0.5)
		survol.scale = Vector3.ONE
		survol.visible = true
	elif survol_info.has("colonne"):
		var col: Vector2i = survol_info["colonne"]
		survol.position = Vector3(col.x + 0.5, 0.02, col.y + 0.5)
		survol.scale = Vector3(1.0, 0.04, 1.0)
		survol.visible = true
	else:
		survol.visible = false
	var cle_survol: String = str(survol_info.get("cellule", survol_info.get("colonne", "")))
	if cle_survol != dernier_survol:
		dernier_survol = cle_survol
		if vr and cle_survol != "":
			_vibrer(0.08, 0.015)
			_jouer("survol")
	if puzzle.main_idx >= 0 and not resolu and survol_info.has("colonne"):
		var cible: Vector2i = survol_info["colonne"]
		var avant: Vector2i = puzzle.main_pos
		puzzle.colonne(cible.x, cible.y)
		if puzzle.main_pos != avant:
			_maj_pieces()


func _viser_souris(pos: Vector2) -> void:
	if camera_pc == null:
		return
	_maj_visee(camera_pc.project_ray_origin(pos), camera_pc.project_ray_normal(pos))


# ---------------------------------------------------------------- caméra PC

func _centre_plateau() -> Vector3:
	var t: Vector3i = puzzle.taille
	return plateau.to_global(Vector3(t.x * 0.5 + 1.0, t.y * 0.55, t.z * 0.5))


func _placer_camera_pc() -> void:
	if camera_pc == null:
		return
	var cible: Vector3 = _centre_plateau()
	var dir: Vector3 = Vector3(sin(orbite_lacet) * cos(orbite_tangage), sin(orbite_tangage), cos(orbite_lacet) * cos(orbite_tangage))
	camera_pc.global_position = cible + dir * orbite_distance
	camera_pc.look_at(cible, Vector3.UP)


# ---------------------------------------------------------------- entrées

func _unhandled_input(event: InputEvent) -> void:
	if vr or mode_captures:
		return
	if event is InputEventKey:
		var k: InputEventKey = event
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_ESCAPE:
			_basculer_menu()
			return
		if ui_menu.visible:
			return
		if k.ctrl_pressed and k.keycode == KEY_Z:
			cmd_annuler()
			return
		match k.physical_keycode:
			KEY_W, KEY_UP:
				cmd_direction(0, 1, camera_pc)
				return
			KEY_S, KEY_DOWN:
				cmd_direction(0, -1, camera_pc)
				return
			KEY_A, KEY_LEFT:
				cmd_direction(-1, 0, camera_pc)
				return
			KEY_D, KEY_RIGHT:
				cmd_direction(1, 0, camera_pc)
				return
		match k.keycode:
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				if resolu:
					cmd_niveau_suivant()
				else:
					cmd_poser()
			KEY_R:
				cmd_tourner()
			KEY_T:
				cmd_basculer()
			KEY_TAB:
				cmd_suivant()
			KEY_G:
				cmd_gravite()
			KEY_U, KEY_BACKSPACE:
				cmd_annuler()
			KEY_H:
				cmd_indice()
			KEY_F5:
				cmd_recommencer()
			KEY_N:
				if resolu:
					cmd_niveau_suivant()
				else:
					cmd_niveau(1)
			KEY_B:
				cmd_niveau(-1)
			KEY_M:
				cmd_musique()
	elif event is InputEventMouseButton:
		var b: InputEventMouseButton = event
		if b.button_index == MOUSE_BUTTON_RIGHT:
			orbite_active = b.pressed
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			orbite_distance = maxf(0.5, orbite_distance - 0.1)
			_placer_camera_pc()
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			orbite_distance = minf(3.5, orbite_distance + 0.1)
			_placer_camera_pc()
		elif b.pressed and b.button_index == MOUSE_BUTTON_LEFT and not ui_menu.visible:
			_viser_souris(b.position)
			cmd_clic()
	elif event is InputEventMouseMotion:
		var m: InputEventMouseMotion = event
		if orbite_active:
			orbite_lacet -= m.relative.x * 0.008
			orbite_tangage = clampf(orbite_tangage + m.relative.y * 0.006, 0.1, 1.35)
			_placer_camera_pc()
		if not ui_menu.visible:
			_viser_souris(m.position)


func _appui(ctrl: XRController3D, nom: String, cle: String) -> bool:
	var etat: bool = false
	if nom == "trigger" or nom == "grip":
		etat = ctrl.get_float(nom) > 0.6
	else:
		etat = ctrl.is_button_pressed(nom)
	var avant: bool = boutons.get(cle, false)
	boutons[cle] = etat
	return etat and not avant


func _process(delta: float) -> void:
	temps += delta
	if statut_temps > 0.0:
		statut_temps -= delta
		if statut_temps <= 0.0:
			statut = ""
			_maj_ui()
	if portail_disque != null and portail_disque.visible:
		portail_mat.emission_energy_multiplier = 2.6 + 0.6 * sin(temps * 3.0)
	if vr and main_d != null:
		_process_vr(delta)


func _process_vr(delta: float) -> void:
	if not recentre_auto and temps > 1.5:
		recentre_auto = true
		cmd_recentrer()
	if _appui(main_g, "primary_click", "g_clic_stick"):
		cmd_recentrer()
	var o: Vector3 = main_d.global_position
	var d: Vector3 = -main_d.global_transform.basis.z
	_maj_visee(o, d)
	rayon_mat.albedo_color = Color(1.0, 0.75, 0.3) if survol.visible else Color(0.45, 0.95, 1.0, 0.6)
	var longueur: float = 1.5
	if survol.visible:
		longueur = clampf(o.distance_to(plateau.to_global(survol.position)), 0.05, 3.0)
	rayon.scale = Vector3(1.0, 1.0, longueur)
	rayon.position = Vector3(0.0, 0.0, -longueur * 0.5)
	if _appui(main_d, "trigger", "d_gachette"):
		cmd_clic()
	if _appui(main_d, "ax_button", "d_a"):
		cmd_tourner()
	if _appui(main_d, "by_button", "d_b"):
		cmd_basculer()
	if _appui(main_d, "grip", "d_poignee"):
		cmd_suivant()
	var sd: Vector2 = main_d.get_vector2("primary")
	var arme_d: bool = boutons.get("d_stick", true)
	if sd.length() < 0.35:
		boutons["d_stick"] = true
	elif arme_d and sd.length() > 0.75:
		boutons["d_stick"] = false
		if absf(sd.x) > absf(sd.y):
			cmd_direction(1 if sd.x > 0.0 else -1, 0, camera_xr)
		else:
			cmd_direction(0, 1 if sd.y > 0.0 else -1, camera_xr)
	if _appui(main_g, "ax_button", "g_x"):
		cmd_annuler()
	if _appui(main_g, "by_button", "g_y"):
		cmd_indice()
	if _appui(main_g, "trigger", "g_gachette"):
		cmd_niveau_suivant()
	if _appui(main_g, "grip", "g_poignee"):
		cmd_gravite()
	if _appui(main_g, "menu_button", "g_menu"):
		cmd_recommencer()
	var sg: Vector2 = main_g.get_vector2("primary")
	if absf(sg.y) > 0.5 and absf(sg.y) > absf(sg.x):
		hauteur_table = clampf(hauteur_table + sg.y * delta * 0.25, 0.5, 1.4)
		_placer_plateau()
	var arme_g: bool = boutons.get("g_stick", true)
	if absf(sg.x) < 0.3:
		boutons["g_stick"] = true
	elif arme_g and absf(sg.x) > 0.8 and absf(sg.x) > absf(sg.y):
		boutons["g_stick"] = false
		cmd_niveau(1 if sg.x > 0.0 else -1)


# ---------------------------------------------------------------- captures (CI)

func _mode_captures(dossier: String) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	var lignes: PackedStringArray = PackedStringArray()
	var echecs: int = 0
	for n in range(liste_niveaux.size()):
		var niv: Dictionary = liste_niveaux[n]
		_charger_niveau(n)
		var ok: bool = not puzzle.est_resolu()
		var detail: String = "" if ok else "déjà résolu au départ"
		if ok:
			for op in niv["demo"]:
				if not puzzle.executer(op):
					ok = false
					detail = "action refusée : %s" % str(op)
					break
		if ok and not puzzle.est_resolu():
			ok = false
			detail = "projections incorrectes après la solution de référence"
		if ok and puzzle.coups != int(niv["record"]):
			ok = false
			detail = "%d coups au lieu de %d" % [puzzle.coups, int(niv["record"])]
		if not ok:
			echecs += 1
		lignes.append("%s niveau %d (%s) %s" % ["OK   " if ok else "ECHEC", n + 1, String(niv["nom"]), detail])
	await _capture(dossier, "01_niveau1_depart", 0, 0, false, false, false)
	await _capture(dossier, "02_niveau5_en_cours", 4, 5, false, false, false)
	await _capture(dossier, "03_niveau7_vue_joueur", 6, 2, true, true, false)
	await _capture(dossier, "04_niveau9_piliers", 8, 0, false, false, false)
	await _capture(dossier, "05_niveau10_resolu", 9, -1, false, false, false)
	await _capture(dossier, "06_menu", 0, 0, false, false, true)
	await _capture(dossier, "07_inversion_suspendu", 11, -1, false, false, false)
	await _capture(dossier, "08_inversion_tiroir", 17, 1, false, false, false)
	await _capture(dossier, "09_inversion_resolu", 19, -1, false, true, false)
	await _capture(dossier, "10_miroir_tour_de_cristal", 23, -1, false, false, false)
	await _capture(dossier, "11_miroir_vitrail", 27, 1, false, false, false)
	await _capture(dossier, "12_miroir_resolu", 29, -1, false, false, false)
	await _capture(dossier, "13_labyrinthe_plaque", 32, 0, false, false, false)
	await _capture(dossier, "14_labyrinthe_impasse", 35, 4, false, false, false)
	await _capture(dossier, "15_labyrinthe_resolu", 39, -1, false, true, false)
	await _capture(dossier, "16_infini_pont_de_verre", 43, 1, false, false, false)
	await _capture(dossier, "17_infini_dedale_suspendu", 48, 1, false, false, false)
	await _capture(dossier, "18_infini_final", 49, -1, false, false, false)
	if echecs == 0:
		lignes.append("TOUS LES NIVEAUX OK")
	else:
		lignes.append("%d NIVEAU(X) EN ECHEC" % echecs)
	var f: FileAccess = FileAccess.open(dossier.path_join("rapport_tests.txt"), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lignes) + "\n")
		f.close()
	print("\n".join(lignes))
	get_tree().quit(echecs)


func _capture(dossier: String, nom: String, n: int, nb_ops: int, avec_indice: bool, vue_joueur: bool, avec_menu: bool) -> void:
	_charger_niveau(n)
	var demo: Array = liste_niveaux[n]["demo"]
	var limite: int = demo.size() if nb_ops < 0 else mini(nb_ops, demo.size())
	for k in range(limite):
		puzzle.executer(demo[k])
	indice = avec_indice
	_rafraichir()
	if vue_joueur:
		camera_pc.global_position = Vector3(0.0, hauteur_table + 0.6, 0.1)
		var t: Vector3i = puzzle.taille
		camera_pc.look_at(plateau.to_global(Vector3(t.x * 0.5, 0.0, t.z * 0.5)), Vector3.UP)
	else:
		_placer_camera_pc()
	ui_menu.visible = avec_menu
	if avec_menu:
		_maj_menu()
	for _i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dossier.path_join(nom + ".png"))
	ui_menu.visible = false
