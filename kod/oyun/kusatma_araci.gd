class_name KusatmaAraci
extends Node3D
## 0.76 kuşatma araçları: mancınık, balista, ağır mancınık (gedik açar), yürüyen kule ve garnizonun sur balistası.
## Koçbaşı ve merdivenler Dunya'dadır. Araç, yanındaki mürettebatla çalışır; canı bitince kırılır,
## mürettebat onarır. Oyuncu mancınık ya da balistanın başına geçip kendisi nişan alabilir.

const Kule := preload("res://kod/oyun/kusatma_kulesi.gd")
## ad, mürettebat, can, yeniden kurma süresi (sn), hasar, darbe yarıçapı, menzil
const TUR := {
	"mancinik": ["Mancınık", 2, 240.0, 8.0, 80.0, 2.6, 62.0],
	"balista": ["Balista", 1, 170.0, 5.0, 90.0, 0.0, 70.0],
	"agir": ["Ağır mancınık", 2, 320.0, 0.0, 0.0, 0.0, 0.0],
	"kule": ["Kuşatma kulesi", 3, 520.0, 0.0, 0.0, 0.0, 0.0],
	"sur": ["Sur balistası", 0, 150.0, 9.0, 55.0, 0.0, 70.0],
}
const ONARIM := 11.0         # tam mürettebatla kırık aracı ayağa kaldırma süresi
const YANAS := 3.0           # oyuncunun araca uzanabildiği mesafe
const KULE_YOL := 13.0       # kulenin sura kadar yürüyeceği mesafe
const YERCEKIMI := 9.8
const GULLE_AZAMI := 10

static var hepsi: Array[KusatmaAraci] = []
static var gulleler: Array = []  # [düğüm, konum, hız, araç, ömür, delinen]
static var onarim_carpani := 1.0

var tur := "mancinik"
var takim := 0
var can := 100.0
var kirik := false
var onarim := 0.0
var sayac := 0.0             # yeniden kurma
var bitti := false           # kule vardı, gedik açıldı
var kullanan: Oyuncu = null
var guc := 0.0               # oyuncunun gerdiği güç 0..1
var ekip := 0
var x_yeri := 0.0            # kulenin yanaşacağı merdiven yeri
var _kol: Node3D
var _govde: Node3D
var _ekip_sayac := 0.0
var _nisan: MeshInstance3D
var _duman_sayac := 0.0

static var _ag := {}
static var _malzeme: StandardMaterial3D

static func sifirla() -> void:
	hepsi.clear()
	gulleler.clear()

static func kur(ebeveyn: Node3D, t: String, konum: Vector3) -> KusatmaAraci:
	var a := KusatmaAraci.new()
	a.tur = t
	a.name = "Arac_" + t
	a.can = TUR[t][2]
	a.takim = Dunya.saldiran() if t != "sur" else 1 - Dunya.saldiran()
	a.sayac = float(TUR[t][3]) * 0.6
	ebeveyn.add_child(a)
	a.position = konum
	a._gorsel()
	hepsi.append(a)
	return a

func _exit_tree() -> void:
	hepsi.erase(self)
	for g in gulleler.filter(func(x): return x[3] == self):
		if is_instance_valid(g[0]):
			g[0].queue_free()
		gulleler.erase(g)
	if kullanan != null and is_instance_valid(kullanan):
		kullanan.arac = null

func ad() -> String:
	return TUR[tur][0]

func gereken() -> int:
	return TUR[tur][1]

func atar() -> bool:
	return tur in ["mancinik", "balista", "sur"]

# ---------------------------------------------------------------- görsel

static func malzeme() -> StandardMaterial3D:
	if _malzeme == null:
		_malzeme = StandardMaterial3D.new()
		_malzeme.vertex_color_use_as_albedo = true
		_malzeme.vertex_color_is_srgb = true
		_malzeme.roughness = 0.92
	return _malzeme

static func _parca(ad_: String, kutular: Array) -> ArrayMesh:
	if not _ag.has(ad_):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in kutular:
			Kule._kutu(st, k[0], k[1], Basis.from_euler(k[3]) if k.size() > 3 else Basis.IDENTITY, k[2])
		_ag[ad_] = st.commit()
	return _ag[ad_]

func _mesh(m: ArrayMesh, e: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = malzeme()
	e.add_child(mi)
	return mi

func _gorsel() -> void:
	var a := Color(0.33, 0.27, 0.2)
	var t := Color(0.46, 0.39, 0.29)
	var dm := Color(0.2, 0.2, 0.22)
	match tur:
		"kule":
			_govde = Kule.kur()
			add_child(_govde)
			_carpisma(false)
		"mancinik":
			_govde = Node3D.new()
			add_child(_govde)
			_mesh(_parca("mancinik", [
				[Vector3(-0.8, 0.45, 0), Vector3(0.22, 0.26, 3.0), a], [Vector3(0.8, 0.45, 0), Vector3(0.22, 0.26, 3.0), a],
				[Vector3(0, 0.45, 1.3), Vector3(1.7, 0.2, 0.2), a], [Vector3(0, 0.45, -1.3), Vector3(1.7, 0.2, 0.2), a],
				[Vector3(-0.8, 1.1, -0.3), Vector3(0.2, 1.3, 0.24), t], [Vector3(0.8, 1.1, -0.3), Vector3(0.2, 1.3, 0.24), t],
				[Vector3(0, 1.75, -0.3), Vector3(1.9, 0.22, 0.22), t],
				[Vector3(-1.0, 0.35, 1.0), Vector3(0.14, 0.7, 0.7), a], [Vector3(1.0, 0.35, 1.0), Vector3(0.14, 0.7, 0.7), a],
				[Vector3(-1.0, 0.35, -1.0), Vector3(0.14, 0.7, 0.7), a], [Vector3(1.0, 0.35, -1.0), Vector3(0.14, 0.7, 0.7), a],
				[Vector3(0, 0.75, 0.9), Vector3(1.5, 0.16, 0.16), dm]]), _govde)
			_kol = Node3D.new()
			_kol.position = Vector3(0, 0.7, -0.2)
			_govde.add_child(_kol)
			_mesh(_parca("mancinik_kol", [[Vector3(0, 0.95, 0), Vector3(0.18, 1.9, 0.18), t], [Vector3(0, 1.95, 0.08), Vector3(0.5, 0.12, 0.5), a]]), _kol)
		"balista", "sur":
			_govde = Node3D.new()
			add_child(_govde)
			_mesh(_parca("balista_ayak", [
				[Vector3(0, 0.5, 0), Vector3(0.24, 1.0, 0.24), a], [Vector3(0, 0.12, 0), Vector3(1.3, 0.16, 0.2), a], [Vector3(0, 0.12, 0), Vector3(0.2, 0.16, 1.5), a]]), self)
			_govde.position.y = 1.1
			_mesh(_parca("balista", [
				[Vector3(0, 0, 0), Vector3(0.2, 0.18, 2.0), t], [Vector3(0, 0.02, -0.75), Vector3(0.7, 0.3, 0.2), a],
				[Vector3(-0.75, 0.02, -0.6), Vector3(1.0, 0.1, 0.1), a, Vector3(0, 0.35, 0)], [Vector3(0.75, 0.02, -0.6), Vector3(1.0, 0.1, 0.1), a, Vector3(0, -0.35, 0)],
				[Vector3(0, 0.14, -0.3), Vector3(0.06, 0.06, 1.5), dm]]), _govde)

func _carpisma(acik: bool) -> void:
	for c in _govde.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", not acik)

# ---------------------------------------------------------------- mürettebat

func ekip_noktasi(i: int) -> Vector3:
	var yan := -1.0 if i % 2 == 0 else 1.0
	if tur == "kule":
		return global_position + Vector3(yan * 2.3, 0, 5.8 + float(i / 2) * 1.2)
	return global_position + Vector3(yan * 1.5, 0, 0.6 + float(i / 2) * 1.2)

func calisir() -> bool:
	return not bitti and takim == Dunya.saldiran()

## Araçlarda beklemesine izin verilen en çok kişi (koçbaşı ekibi ayrı). Geçit açılıp
## hücum emri verilince ekiplerin çoğu orduya döner.
static func gorev_siniri(piyade: int) -> int:
	var hucum := false
	if Savas.ornek != null and (Dunya.kapi_kirik or Dunya.gedik or hepsi.any(func(a): return a.tur == "kule" and a.bitti)):
		hucum = (Savas.ornek.muttefik_birlikleri if not Dunya.savunma else Savas.ornek.dusman_birlikleri).any(func(b): return b.tur == "piyade" and b.emir == Birlik.Emir.SALDIR)
	return int(piyade * (0.2 if hucum else 0.5))

static func gorevi_birak(k: Node3D) -> void:
	k.remove_meta("arac")
	k.remove_meta("arac_yer")

## Yarım saniyede bir (Savas çağırır): boş yerlere surun dışındaki en yakın piyadeyi yollar,
## işi biten, dışarıdan ayrılan ya da sınırı aşan ekipleri salar.
static func ekip_dagit() -> void:
	var bos: Array = []
	var gorevli: Array = []
	var piyade := 0
	for s in Savasci.hepsi:
		if s.takim != Dunya.saldiran() or not s.savasiyor() or not s.govde is Asker:
			continue
		piyade += 1
		var k: Asker = s.govde
		if k.has_meta("koc") and Dunya.koc != null and not Dunya.kapi_kirik:
			continue
		var disarida := Dunya.taraf(k.global_position) == 0 and k.global_position.y < 0.6
		if k.has_meta("arac"):
			var a = k.get_meta("arac")
			if is_instance_valid(a) and a.calisir() and disarida:
				gorevli.append(k)
				continue
			gorevi_birak(k)
		if disarida:
			bos.append(k)
	var sinir := gorev_siniri(piyade)
	if gorevli.size() > sinir:
		# Önce atıcı araçların ekibi döner; kule ve gedik yolu açar
		gorevli.sort_custom(func(x, y): return int(x.get_meta("arac").atar()) > int(y.get_meta("arac").atar()))
		while gorevli.size() > sinir:
			gorevi_birak(gorevli.pop_front())
		return
	var dolu := {}
	for k in gorevli:
		dolu[[k.get_meta("arac"), int(k.get_meta("arac_yer"))]] = true
	# Her araca önce bir kişi, sonra ikinci, üçüncü
	for i in 3:
		for a in hepsi:
			if i >= a.gereken() or not a.calisir() or dolu.has([a, i]) or bos.is_empty() or gorevli.size() >= sinir:
				continue
			var n: Vector3 = a.ekip_noktasi(i)
			var en: Asker = bos[0]
			for k in bos:
				if k.global_position.distance_squared_to(n) < en.global_position.distance_squared_to(n):
					en = k
			bos.erase(en)
			en.set_meta("arac", a)
			en.set_meta("arac_yer", i)
			gorevli.append(en)

## Askerin yürüyeceği yer; görevi yoksa ya da dibinde düşman varsa INF.
static func gorev_yeri(k: Asker) -> Vector3:
	if not k.has_meta("arac"):
		return Vector3.INF
	var a = k.get_meta("arac")
	if not is_instance_valid(a) or not a.calisir():
		return Vector3.INF
	for s in Savasci.yakindakiler(k.global_position, 4.0):
		if s.takim != Dunya.saldiran() and s.savasiyor() and absf(s.govde.global_position.y - k.global_position.y) < 1.5 and s.govde.global_position.distance_to(k.global_position) < 4.0:
			return Vector3.INF
	return a.ekip_noktasi(int(k.get_meta("arac_yer")))

func _ekip_say() -> void:
	ekip = 0
	for s in Savasci.hepsi:
		if s.takim == Dunya.saldiran() and s.savasiyor() and s.govde is Asker and s.govde.has_meta("arac") and s.govde.get_meta("arac") == self and s.govde.global_position.distance_to(ekip_noktasi(int(s.govde.get_meta("arac_yer")))) < 1.6:
			ekip += 1
	if kullanan != null:
		ekip = mini(gereken(), ekip + 2)

func oran() -> float:
	return 1.0 if gereken() == 0 else float(ekip) / gereken()

# ---------------------------------------------------------------- akış

func _physics_process(delta: float) -> void:
	if Savas.ornek == null or not Savas.ornek.savasiyor():
		for g in gulleler:  # biten savaşta havada taş kalmasın
			if is_instance_valid(g[0]):
				g[0].queue_free()
		gulleler.clear()
		return
	if hepsi.size() > 0 and hepsi[0] == self:
		_gulle_tik(delta)
	_ekip_sayac -= delta
	if _ekip_sayac <= 0.0:
		_ekip_sayac = 0.25
		_ekip_say()
	if bitti:
		return
	if kirik:
		if takim == Dunya.saldiran() and ekip > 0:
			onarim += delta * oran() * onarim_carpani
			if onarim >= ONARIM:
				kirik = false
				onarim = 0.0
				can = float(TUR[tur][2]) * 0.6
				_govde_egim(0.0)
				if not Dunya.savunma:
					Savas.ornek._duyur("%s onarıldı" % ad(), 2.0)
		return
	match tur:
		"kule": _kule_tik(delta)
		"agir": _agir_tik(delta)
		_: _atis_tik(delta)

func _kule_tik(delta: float) -> void:
	if ekip == 0:
		return
	position.z = maxf(Dunya.SUR_Z + 2.0, position.z - (0.35 + 0.65 * oran()) * delta)
	if position.z <= Dunya.SUR_Z + 2.0:
		bitti = true
		_carpisma(true)
		Ses.cal("temas_tahta", global_position + Vector3.UP * 4.0, 3.0, 0.6)
		Savas.ornek._duyur("Düşman kulesi sura yanaştı!" if Dunya.savunma else "Kuşatma kulesi sura yanaştı!", 2.5)

func _agir_tik(delta: float) -> void:
	var h := Dunya.agir_hedef()
	if not is_instance_valid(Dunya.batarya) or h.is_empty():
		bitti = true
		return
	if ekip == 0 or not Dunya.batarya.ilerle(delta * oran()):
		return
	var d := get_parent() as Dunya
	if h[0] == "gedik":
		d.sur_yik(h[1])
		Savas.ornek._duyur(("Düşman %s suru yıktı! Yedeği gediğe sür." if Dunya.savunma else "%s surda gedik açıldı! Avluya ilerle.") % (("sol" if h[1] > 0.0 else "sağ") if Dunya.savunma else ("Sağ" if h[1] > 0.0 else "Sol")), 3.0)
	else:
		d.kule_yik(h[1])
		Savas.ornek._duyur("Köşe kulesi çöktü!", 2.5)
	h = Dunya.agir_hedef()
	if h.is_empty():
		bitti = true
	elif h[0] == "gedik":
		Dunya.batarya.yonel(Vector3(h[1], 3.0, Dunya.SUR_Z + 2.0), Dunya._parcalar[h[1]])
	else:
		Dunya.batarya.yonel(Vector3(h[1], 5.0, Dunya.SUR_Z + 3.0), null)

## Üstünde durduğu kule çöktü: onarılmaz.
func cok() -> void:
	kirik = true
	bitti = true
	visible = false

func _atis_tik(delta: float) -> void:
	if sayac > 0.0:
		sayac = maxf(0.0, sayac - delta * oran())
		if _kol != null and kullanan == null:
			_kol.rotation.x = 1.1 * (1.0 - sayac / float(TUR[tur][3]))
	if kullanan != null:
		return  # oyuncu nişan alıyor
	if sayac > 0.0:
		return
	var h := _hedef_sec()
	if not h.is_finite():
		sayac = 1.0
		return
	if not h.is_equal_approx(global_position):
		var f := h - global_position
		rotation.y = atan2(-f.x, -f.z)
	var sapma := 1.4 if tur == "mancinik" else 0.35
	h += Vector3(randf_range(-sapma, sapma), 0, randf_range(-sapma, sapma))
	_at(_hiz_bul(h))

func cikis() -> Vector3:
	return global_position + (Vector3(0, 2.6, 0) if tur == "mancinik" else Vector3(0, 1.3, 0) - global_transform.basis.z * 0.8)

## Hedefe giden atış hızı: mancınık yüksek yaylı, balista düz.
func _hiz_bul(h: Vector3) -> Vector3:
	var f := h - cikis()
	var yatay := Vector2(f.x, f.z).length()
	var t := clampf(yatay / 17.0, 1.2, 3.4) if tur == "mancinik" else maxf(0.1, yatay / 48.0)
	return Vector3(f.x / t, f.y / t + 0.5 * YERCEKIMI * t, f.z / t)

func _hedef_sec() -> Vector3:
	if tur == "sur":
		var araclar: Array = hepsi.filter(func(a): return a.takim != takim and not a.kirik and not a.bitti and a.tur != "agir")
		if not araclar.is_empty() and randf() < 0.55:
			var a: KusatmaAraci = araclar[randi() % araclar.size()]
			return a.global_position + Vector3(0, 1.2 if a.tur != "kule" else 3.0, 1.0 if a.tur == "kule" else 0.0)
	elif randf() < 0.35:
		for a in hepsi:
			if a.takim != takim and not a.kirik:
				return a.global_position + Vector3.UP * 1.0
	var en := Vector3.INF
	var en_p := 0.0
	var menzil: float = TUR[tur][6]
	for i in 10:
		var s: Savasci = Savasci.hepsi[randi() % Savasci.hepsi.size()] if not Savasci.hepsi.is_empty() else null
		if s == null or s.takim == takim or not s.savasiyor():
			continue
		var p: Vector3 = s.govde.global_position
		if p.distance_to(global_position) > menzil:
			continue
		var puan := 1.0
		var temiz := true
		if tur == "mancinik":
			for d in Savasci.hepsi:
				if d.savasiyor() and d.govde.global_position.distance_to(p) < 3.6:
					if d.takim == takim:
						temiz = false
						break
					puan += 1.0
		elif takim == Dunya.saldiran() and Dunya.taraf(p) == 2 and not Dunya.kapi_kirik:
			puan = 0.2  # sur arkası: düz atış duvara çarpar
		if temiz and puan > en_p:
			en_p = puan
			en = p + Vector3.UP * (1.1 if tur != "mancinik" else 0.2)
	return en if en_p >= 0.5 else Vector3.INF

func _at(hiz: Vector3) -> void:
	sayac = TUR[tur][3]
	if _kol != null:
		_kol.rotation.x = 0.0
	if gulleler.size() >= GULLE_AZAMI:
		return
	var mi := MeshInstance3D.new()
	if tur == "mancinik":
		if not _ag.has("gulle"):
			var k := SphereMesh.new()
			k.radius = 0.26
			k.height = 0.52
			k.radial_segments = 8
			k.rings = 4
			_ag["gulle"] = k
		mi.mesh = _ag["gulle"]
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("524942")
		mi.material_override = m
	else:
		mi.mesh = _parca("cubuk", [[Vector3.ZERO, Vector3(0.07, 0.07, 1.5), Color(0.5, 0.36, 0.22)], [Vector3(0, 0, -0.8), Vector3(0.13, 0.13, 0.25), Color(0.25, 0.25, 0.28)]])
		mi.material_override = malzeme()
	get_parent().add_child(mi)
	mi.global_position = cikis()
	gulleler.append([mi, cikis(), hiz, self, 6.0, []])
	Ses.cal("temas_tahta", global_position + Vector3.UP, 0.0, 0.8)

static func _gulle_tik(delta: float) -> void:
	for g in gulleler.duplicate():
		if not is_instance_valid(g[0]) or not is_instance_valid(g[3]):
			gulleler.erase(g)
			continue
		var a: KusatmaAraci = g[3]
		var once: Vector3 = g[1]
		g[2] = (g[2] as Vector3) + Vector3.DOWN * YERCEKIMI * delta
		var son: Vector3 = once + g[2] * delta
		g[4] -= delta
		var vurdu := false
		var nokta := son
		var iz := _isin(once, son, a)
		# Balista oku ince mazgal taşını kırıp geçer; surun gövdesinde durur.
		if not iz.is_empty() and not (a.tur != "mancinik" and iz.position.y > Dunya.SUR_H - 0.05 and absf(iz.position.z - Dunya.SUR_Z) < 2.4):
			vurdu = true
			nokta = iz.position
		if a.tur != "mancinik":  # ok: yolundaki savaşçıları deler
			for s in Savasci.hepsi:
				if s.takim == a.takim or not s.savasiyor() or g[5].has(s):
					continue
				var p: Vector3 = s.govde.global_position + Vector3.UP * 1.0
				if Geometry3D.get_closest_point_to_segment(p, once, nokta).distance_to(p) < 0.75:
					g[5].append(s)
					s.darbe_al(a._atan(), TUR[a.tur][4], 0.7)
					Ses.cal("ok_beden", p)
					if g[5].size() >= 2:
						vurdu = true
						nokta = p
						break
		vurdu = _araca_carpti(a, once, nokta) or vurdu
		if vurdu or son.y < -1.0 or g[4] <= 0.0:
			if vurdu:
				a._patla(nokta)
			g[0].queue_free()
			gulleler.erase(g)
			continue
		g[1] = son
		g[0].global_position = son
		if a.tur != "mancinik" and (g[2] as Vector3).length() > 0.1:
			g[0].look_at(son + g[2], Vector3.UP if absf((g[2] as Vector3).normalized().y) < 0.99 else Vector3.RIGHT)

func _atan() -> Savasci:
	return kullanan.savasci if kullanan != null and is_instance_valid(kullanan) else null

static func _araca_carpti(a: KusatmaAraci, once: Vector3, son: Vector3) -> bool:
	for h in hepsi:
		if h.takim == a.takim or h.kirik or h.bitti:
			continue
		var m: Vector3 = h.global_position + (Vector3(0, 3.0, 3.0) if h.tur == "kule" else Vector3(0, 1.0, 0))
		if Geometry3D.get_closest_point_to_segment(m, once, son).distance_to(m) < (2.6 if h.tur == "kule" else 1.5):
			h.hasar_al(TUR[a.tur][4])
			return true
	return false

func _patla(p: Vector3) -> void:
	if tur != "mancinik":
		return
	Ses.cal("temas_tas", p, 1.0, 0.7)
	var r: float = TUR[tur][5]
	for s in Savasci.hepsi.duplicate():
		if not s.savasiyor():
			continue
		var m: float = (s.govde.global_position + Vector3.UP * 0.6).distance_to(p)
		if m < r and (s.takim != takim or m < 1.2):
			s.darbe_al(_atan(), float(TUR[tur][4]) * lerpf(1.0, 0.35, m / r), 0.9)
	for h in hepsi:
		if h.takim != takim and not h.kirik and h.global_position.distance_to(p) < r + 0.8:
			h.hasar_al(TUR[tur][4])

func hasar_al(n: float) -> void:
	if kirik or bitti:
		return
	can -= n
	if can > 0.0:
		return
	can = 0.0
	kirik = true
	onarim = 0.0
	birak()
	_govde_egim(0.16)
	if Dunya.savunma:
		Savas.ornek._duyur("Sur balistamız kırıldı!" if takim == 0 else "Düşmanın aracı kırıldı: %s" % ad(), 2.5)
	elif takim == 0:
		Savas.ornek._duyur("%s kırıldı! Mürettebat onarıyor." % ad(), 2.5)
	else:
		Savas.ornek._duyur("Sur balistası sustu!", 2.5)

func _govde_egim(a: float) -> void:
	if _govde != null:
		_govde.rotation.z = a

# ---------------------------------------------------------------- oyuncu kontrolü

## Oyuncunun uzanabildiği, başına geçilebilecek araç.
static func yakin(o: Oyuncu) -> KusatmaAraci:
	for a in hepsi:
		if a.takim == 0 and a.atar() and not a.kirik and a.global_position.distance_to(o.global_position) < YANAS:
			return a
	return null

func gec(o: Oyuncu) -> void:
	kullanan = o
	o.arac = self
	guc = 0.0
	o.velocity = Vector3.ZERO
	o.savasci.blok_birak()
	o.rotation.y = 0.0
	rotation.y = 0.0
	o.global_position = _oyuncu_yeri()

func birak() -> void:
	if kullanan != null and is_instance_valid(kullanan):
		kullanan.arac = null
	kullanan = null
	guc = 0.0
	if _nisan != null:
		_nisan.visible = false

## Mancınıkta kolun yanında durulur ki görüş kapanmasın.
func _oyuncu_yeri() -> Vector3:
	var b := global_transform.basis
	return global_position + (b.x * 1.75 + b.z * 0.5 if tur == "mancinik" else b.z * 1.9) + Vector3.UP * 0.05

## Oyuncu her fizik karesinde çağırır. yon: kamera bakışı.
func kullan(yon: Vector3, basili: bool, birakti: bool, delta: float) -> void:
	rotation.y = atan2(-yon.x, -yon.z)
	kullanan.global_position = _oyuncu_yeri()
	if tur != "mancinik" and _govde != null:
		_govde.rotation.x = clampf(asin(clampf(yon.y, -1.0, 1.0)), -0.4, 0.6)
	if basili and sayac <= 0.0:
		guc = minf(1.0, guc + delta / 1.4)
	if _kol != null:
		_kol.rotation.x = 0.55 + 0.55 * guc if sayac <= 0.0 else 1.1 * (1.0 - sayac / float(TUR[tur][3]))
	var hiz := atis_hizi(yon)
	_nisan_ciz(hiz)
	if birakti:
		if guc > 0.12 and sayac <= 0.0:
			_at(hiz)
			kullanan._sars(0.4)
		guc = 0.0

func atis_hizi(yon: Vector3) -> Vector3:
	if tur == "mancinik":
		var yatay := Vector3(yon.x, 0, yon.z).normalized()
		var aci := clampf(asin(clampf(yon.y, -1.0, 1.0)) + deg_to_rad(38.0), deg_to_rad(20.0), deg_to_rad(65.0))
		return (yatay * cos(aci) + Vector3.UP * sin(aci)) * lerpf(11.0, 25.0, guc)
	# Balista: nişan noktasının gösterdiği yere, düşüşü hesaba katarak
	var v := lerpf(28.0, 52.0, guc)
	var f := _bakilan(yon) - cikis()
	var t := f.length() / v
	return (f + Vector3.UP * 0.5 * YERCEKIMI * t * t).normalized() * v

static func _isin(a: Vector3, b: Vector3, dugum: Node3D) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	var ist: Array[RID] = []
	for s in Savasci.hepsi:
		if s.govde is CollisionObject3D and (s.govde as CollisionObject3D).collision_layer != 0:
			ist.append((s.govde as CollisionObject3D).get_rid())
	q.exclude = ist
	return dugum.get_world_3d().direct_space_state.intersect_ray(q)

## Ekranın ortasındaki noktanın dünyadaki yeri: önce savaşçı, sonra duvar.
func _bakilan(yon: Vector3) -> Vector3:
	var p: Vector3 = kullanan.kamera.global_position if kullanan != null else cikis()
	var uc := p + yon * 70.0
	var iz := _isin(p, uc, self)
	if not iz.is_empty():
		uc = iz.position
	var en := p.distance_to(uc)
	for s in Savasci.hepsi:
		if s.takim == takim or not s.savasiyor():
			continue
		var m: Vector3 = s.govde.global_position + Vector3.UP * 1.0
		var yakin_n := Geometry3D.get_closest_point_to_segment(m, p, p + yon * 70.0)
		var d := p.distance_to(yakin_n)
		if yakin_n.distance_to(m) < 0.8 and d < en + 2.0:
			en = d
			uc = yakin_n
	return uc if uc.distance_to(cikis()) > 4.0 else cikis() + yon * 30.0

## Güllenin çarpacağı yer; mancınıkta orada halka gösterilir.
func dusus(hiz: Vector3) -> Vector3:
	var p := cikis()
	for i in 60:
		hiz.y -= YERCEKIMI * 0.1
		var son := p + hiz * 0.1
		# Yalnız sur yakınında ışın at: açık alanda zemin denklemi yeter
		if minf(p.z, son.z) < Dunya.SUR_Z + 6.0 and p.y < 12.0:
			var iz := _isin(p, son, self)
			if not iz.is_empty():
				return iz.position
		if son.y <= 0.0 and hiz.y < 0.0:
			return Vector3(son.x, 0.0, son.z)
		p = son
	return p

func _nisan_ciz(hiz: Vector3) -> void:
	if tur != "mancinik":
		return
	if _nisan == null:
		_nisan = MeshInstance3D.new()
		var h := TorusMesh.new()
		h.inner_radius = 2.1
		h.outer_radius = 2.4
		h.rings = 20
		h.ring_segments = 4
		_nisan.mesh = h
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.95, 0.75, 0.3, 0.8)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_nisan.material_override = m
		_nisan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_nisan.top_level = true
		add_child(_nisan)
	_nisan.visible = guc > 0.05
	_nisan.global_position = dusus(hiz) + Vector3.UP * 0.15

func durum() -> String:
	if kirik:
		return "onarılıyor %%%d" % int(100.0 * onarim / ONARIM)
	if tur == "kule":
		return "yanaştı" if bitti else ("%d m" % ceili(position.z - Dunya.SUR_Z - 2.0) if ekip > 0 else "ekip bekliyor")
	if tur == "agir":
		var h := Dunya.agir_hedef()
		if h.is_empty() or not is_instance_valid(Dunya.batarya):
			return "gedik açık"
		return "%s %d/3" % ["kule" if h[0] == "kule" else ("sağ sur" if (h[1] > 0.0) != Dunya.savunma else "sol sur"), Dunya.batarya.kalan]
	if kullanan != null:
		return "hazır" if sayac <= 0.0 else "kuruluyor %%%d" % int(100.0 * (1.0 - sayac / float(TUR[tur][3])))
	return "atıyor" if ekip > 0 else "ekip bekliyor"

## Tek satır: çalışan/toplam atıcılar, kulenin yolu, gedik
static func ozet() -> String:
	var l := []
	var say := {}
	for a in hepsi:
		if a.takim != Dunya.saldiran():
			continue
		if a.atar():
			var x: Array = say.get(a.tur, [0, 0])
			say[a.tur] = [x[0] + int(not a.kirik and a.ekip > 0), x[1] + 1]
		elif a.tur == "kule":
			l.append("Kule " + (a.durum() if a.bitti or not a.kirik else "kırık"))
		elif not a.bitti:
			l.append("Ağır: " + a.durum())
	for t in say:
		l.append("%s %d/%d" % [TUR[t][0], say[t][0], say[t][1]])
	return "  ·  ".join(l)
