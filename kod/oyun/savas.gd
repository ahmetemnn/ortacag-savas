class_name Savas
extends Node3D
## Bir meydan savaşını yönetir: iki orduyu saf düzeninde dizer, geri sayım,
## oyuncunun emirleri, moral ve bozgun, zafer / yenilgi, yeniden başlatma.

enum Evre { GERI_SAYIM, SAVAS, BITTI }

static var ornek: Savas

const MAVI := Color("41587f")
const KIRMIZI := Color("8a3a2c")
## Bu kadar uzağa kaçan asker savaş alanını terk etmiş sayılır.
const KACIS_SINIRI := 62.0

var muttefik_sayisi := 10  # oyuncu hariç
var dusman_sayisi := 12
var muttefik_okcu := 5
var dusman_okcu := 5
var muttefik_atli := 4
var dusman_atli := 3
var dusman_atli_okcu := 3
var dusman_becerisi := 0.5
var zorluk_profili: Dictionary = {}
var muttefik_becerisi := 0.45

## Kampanyadan gelen savaş: ordular, renkler, modeller (boşsa hızlı savaş).
var kurulum := {}
var ders := 0
var ders_baslangic := Vector3.ZERO
var ders_aci := 0.0  # bu adımda dönülen toplam açı
var ders_son_aci := 0.0

func ders_metni() -> String:
	return Talim.metin(ders, Dokunmatik.ornek != null and Dokunmatik.ornek.dokunmatik_mi())

func _ders_ilerle() -> void:
	if not savasiyor() or ders >= Talim.SON:
		return
	ders += 1
	Ses.cal_2d("celik", -12.0)
	if Talim.kimlik(ders) == "isabet":
		for b in dusman_birlikleri:
			b.emir_ver(Birlik.Emir.SALDIR)
			for a in b.uyeler:
				a.set_physics_process(true)
				a.savasci.can = a.savasci.azami_can
	elif ders >= Talim.SON:  # eğitmen ancak bütün dersler bitince yenilebilir
		for b in dusman_birlikleri:
			for a in b.uyeler:
				a.savasci.olmez = false
				a.savasci.can = a.savasci.azami_can
	elif Talim.kimlik(ders) == "blok" and oyuncu.savasci.durum == Savasci.Durum.BLOK:
		_ders_ilerle()  # kilitli blokla zaten kalkanı kalkık

func _ders_durumu(d: int) -> void:
	var sv := oyuncu.savasci
	var vurdu: bool = d == Savasci.Durum.VURUS and not sv.tekmeliyor
	match Talim.kimlik(ders):
		"blok":
			if d == Savasci.Durum.BLOK:
				_ders_ilerle()
		"vur":
			if vurdu:
				_ders_ilerle()
		"yon":
			if vurdu and oyuncu.son_kaydirmali:
				_ders_ilerle()
		"tekme":
			if sv.tekmeliyor:
				_ders_ilerle()
		"karsi":
			if vurdu and sv._karsi_atak:
				_ders_ilerle()

## Sahaya çıkan asker sayıları [müttefik, düşman] (oyuncu hariç)
var uretilen := [0, 0]

var evre := Evre.GERI_SAYIM
var evre_suresi := 0.0
var kazandi := false
var oldurulen := 0
var oyuncu: Oyuncu
## Son ölümler (sağ üstte öldürme listesi): [öldüren tür, takım, ölen tür, takım, süre]
var olumler: Array = []
var muttefik_canli := 0
var dusman_canli := 0
var muttefik_kacan := 0
var dusman_kacan := 0
var muttefik_birlikleri: Array[Birlik] = []
var dusman_birlikleri: Array[Birlik] = []
var emir := Birlik.Emir.TUT
## Ekranda kısa süre gösterilen duyuru ("Düşman kaçmaya başladı!" gibi)
var duyuru := ""
var duyuru_suresi := 0.0

var mevzi: RefCounted
var _kok: Node3D
var ok_ruzgari := Vector3.ZERO
var camur := 0.0
var gorus := 1.0
const Hava := preload("res://kod/oyun/hava.gd")

static func gorus_orani() -> float:
	return ornek.gorus if is_instance_valid(ornek) else 1.0

func hava_uygula(saat: float, biyom: String) -> void:
	var h := Hava.durum(saat, biyom)
	camur = hava_camuru(h, biyom)
	gorus = h.gorus
	ok_ruzgari = Ok.cephe_ruzgari(saat, biyom)
	if is_instance_valid(_kok):
		_kok.set_meta(&"ok_ruzgari", ok_ruzgari)

static func camur_orani() -> float:
	return ornek.camur if ornek != null else 0.0

static func hava_camuru(hava: Dictionary, biyom: String) -> float:
	if biyom in ["col", "volkan", "kar"]:
		return 0.0
	if hava.has("camur"):
		return clampf(float(hava.camur), 0.0, 1.0)
	if hava.get("tur", "") != "yagmur":
		return 0.0
	return clampf(float(hava.get("yogunluk", 0.0)), 0.0, 1.0)

func mevzi_onayla() -> void:
	if mevzi == null:
		return
	mevzi.uygula(self)
	mevzi = null
	_kok.process_mode = Node.PROCESS_MODE_INHERIT
	evre_suresi = 0.0
	Ses.cal_2d("boru")

var _oyuncu_olum := -1.0
var _moral_sayac := 0.0
var _bozgun_duyuruldu := [false, false]
var _baslangic := [1, 1]

func _ready() -> void:
	ornek = self

func savasiyor() -> bool: return evre == Evre.SAVAS
func geri_sayimda() -> bool: return evre == Evre.GERI_SAYIM
func bitti() -> bool: return evre == Evre.BITTI

# Aynı kaynak ve rütbedeki askerlerin yüzeyleri savaş boyunca paylaşılır.
var zirh_tonlari := [{}, {}, {}]

func baslat() -> void:
	Ses.ortam_muzik("arena" if kurulum.get("turnuva", false) else "", "senlik" if kurulum.get("turnuva", false) else ("gerilim" if not kurulum.get("egitim", false) else "sakin"))
	if is_instance_valid(Dokunmatik.ornek):
		Dokunmatik.ornek.harita_kapat()
		Dokunmatik.ornek.sifirla()  # kilitli blok yeni savaşa taşınmasın
	for ton in zirh_tonlari:
		ton.clear()
	if _kok != null:
		remove_child(_kok)
		_kok.queue_free()
	_kok = Node3D.new()
	_kok.name = "Ordular"
	_kok.set_meta(&"ok_ruzgari", ok_ruzgari)
	add_child(_kok)
	Efekt.kok = _kok
	turnuva_gecen.clear()
	_elenenler.clear()
	secili_grup = 0
	devir_adayi = null
	_komuta_sayac = 0.0
	_moral_sayac = 0.0
	oldurulen = 0
	hucum_basladi = false
	surdan_in = false
	_surda_bekleme = 0.0
	yag_kalan = 4
	_yag_bekle = 0.0
	_gecildi = false
	olumler.clear()
	_oyuncu_olum = -1.0
	muttefik_kacan = 0
	dusman_kacan = 0
	_bozgun_duyuruldu = [false, false]
	duyuru = ""
	muttefik_birlikleri.clear()
	dusman_birlikleri.clear()

	zorluk_profili = Ayarlar.Zorluk.profil("normal" if kurulum.get("egitim", false) or kurulum.get("turnuva", false) or kurulum.has("t_takimlar") else Ayarlar.zorluk)
	var m_renk: Color = kurulum.get("m_renk", MAVI)
	var d_renk: Color = kurulum.get("d_renk", KIRMIZI)
	var turnuva: bool = kurulum.get("turnuva", false)
	var eski_silah := Ayarlar.oyuncu_silah
	if kurulum.get("egitim", false):
		Ayarlar.oyuncu_silah = Ayarlar.SILAH_SINIFLARI.find("kilic")
	elif turnuva and kurulum.has("t_set"):
		Ayarlar.oyuncu_silah = maxi(0, Ayarlar.SILAH_SINIFLARI.find(kurulum["t_set"]))  # turun silah seti
	var eski_menzil: String = Ayarlar.menzilli_silah
	if kurulum.get("t_cesit", "") == "okculuk" and not (eski_menzil.ends_with("yay") or eski_menzil.ends_with("yayi")):
		Ayarlar.menzilli_silah = "uzun_yay"  # yarışa arbalet ve ciritle girilmez
	oyuncu = Oyuncu.olustur(0, m_renk)
	Ayarlar.oyuncu_silah = eski_silah
	Ayarlar.menzilli_silah = eski_menzil
	_kok.add_child(oyuncu)
	oyuncu.global_position = Vector3(0, 0.1, 11.5)
	if kurulum.has("oyuncu"):
		oyuncu.gelisim_uygula(kurulum["oyuncu"])
	if kurulum.has("m_can"):
		oyuncu.savasci.can = oyuncu.savasci.azami_can * clampf(float(kurulum["m_can"]) / 100.0, 0.3, 1.0)
	if turnuva:
		oyuncu.global_position = Dunya.ARENA_MERKEZ + Vector3(0, 0.1, 7.0)
		oyuncu.rotation.y = 0.0
	elif not kurulum.get("egitim", false):  # at üstünde tekme dersi yapılamaz
		oyuncu.yedek_at_koy(Vector3(1.8, 0.0, 12.2), 0.0, m_renk)
	oyuncu.savasci.isabet_etti.connect(func(h: Savasci, _m): if h.oldu_mu(): oldurulen += 1)

	var say := _sayilar()
	var m: Dictionary = say[0]
	var d: Dictionary = say[1]
	uretilen = [0, 0]
	_olu = [0, 0]
	for t in m: uretilen[0] += m[t]
	for t in d: uretilen[1] += d[t]
	var m_model: String = kurulum.get("m_model", "paladin")
	var d_model: String = kurulum.get("d_model", "sovalye")
	var d_beceri: float = kurulum.get("d_beceri", dusman_becerisi)
	var d_ad: String = "Düşman" if kurulum.is_empty() else kurulum.get("dusman_adi", "Düşman")
	var m_beceri: float = kurulum.get("m_beceri", muttefik_becerisi)
	if not kurulum.get("turnuva", false):
		_kiyafet = {
			0: [int(kurulum.get("m_kultur", 0)), float(kurulum.get("m_kademe", 0.8)), kurulum.get("m_renk2", Color("d6ccb6"))],
			1: [int(kurulum.get("d_kultur", 6)), float(kurulum.get("d_kademe", 0.8)), kurulum.get("d_renk2", Color("7a2c25"))],
		}
	else:
		_kiyafet = {}
	seyirci = 0.0
	ok_puani = 0
	ok_hedefleri = []
	if turnuva:
		_seyirci_bagla()
	if kurulum.get("t_cesit", "") == "okculuk":
		_hedefleri_kur()
	if turnuva and kurulum.has("t_takimlar"):
		_turnuva_takimlari()
		m = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
		d = {"piyade": 0, "okcu": 0, "suvari": 0, "atli_okcu": 0}
	if Dunya.savunma:
		_savunma_kur(m, d, m_model, d_model, m_renk, d_renk, d_ad, m_beceri, d_beceri)
	else:
		_ordulari_kur(m, d, turnuva, m_model, d_model, m_renk, d_renk, d_ad, m_beceri, d_beceri)
	var kusatma: bool = kurulum.get("kusatma", false)
	_plan_sec()
	zeka = null
	if _acik_arazi() and Zeka.KISILIK.has(kurulum.get("d_komutan", "")):
		zeka = Zeka.new(self, kurulum["d_komutan"])
	if kurulum.get("egitim", false):
		ders = 0
		ders_baslangic = oyuncu.global_position
		oyuncu.savasci.azami_can *= 1.5
		oyuncu.savasci.can = oyuncu.savasci.azami_can
		oyuncu.savasci.durum_degisti.connect(_ders_durumu)
		oyuncu.savasci.sahte_yapti.connect(func():
			if Talim.kimlik(ders) == "sahte":
				_ders_ilerle())
		oyuncu.savasci.isabet_etti.connect(func(_hedef, _miktar):
			if Talim.kimlik(ders) == "isabet":
				_ders_ilerle())
		for b in dusman_birlikleri:
			b.emir_ver(Birlik.Emir.TUT)
			for a in b.uyeler:
				a.set_physics_process(false)
				a.savasci.olmez = true
	_kok.call_deferred("reset_physics_interpolation")
	emir = Birlik.Emir.TUT

	for s in Savasci.hepsi:
		_savasci_hazirla(s)
	if not turnuva and not kurulum.get("egitim", false):
		lider_belirle()
	_say()
	_baslangic = [maxi(1, muttefik_canli), maxi(1, dusman_canli)]
	_takviye_hazirla(m_model, d_model, m_renk, d_renk, d_ad, m_beceri, d_beceri)
	if turnuva:
		uretilen = [muttefik_canli, dusman_canli]
	evre = Evre.GERI_SAYIM
	evre_suresi = 0.0
	nara_bekleme = 0.0
	mevzi = null
	var g := Dokunmatik.ornek
	if not turnuva and not kusatma and not muttefik_birlikleri.is_empty() and g != null and not g.disaridan_surulur and not OS.get_cmdline_user_args().has("--olcum"):
		# Geniş kanatları birden çok sıraya bölerek kaçış sınırının içinde tut.
		for b in muttefik_birlikleri:
			if b.tur == "suvari":
				b.sutun = mini(7, b.sutun)
				b.sira_araligi = 3.0
			elif b.tur == "okcu":
				b.sutun = mini(9, b.sutun)
		mevzi = preload("res://kod/oyun/mevzi.gd").new(self)
		_kok.process_mode = Node.PROCESS_MODE_DISABLED
		g.komut_acik = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Ses.cal_2d("boru")
	Ses.savas_ugultusu(false)

## Turnuva turu: her takım arenanın bir yanında, ortaya bakar; herkes saldırır.
## Takım 0 oyuncunun takımı (oyuncu + takım arkadaşları), diğerleri 1, 2, 3.
var turnuva_gecen: Array = []
var _elenenler: Array[int] = []

## Aynı fizik adımında birden çok takım düşerse en son elenen önce gelir.
func turnuva_sirasi(ayakta: Array) -> Array:
	var sonuc := ayakta.duplicate()
	var kota := int(kurulum.get("t_gecen", 2))
	for takim in _elenenler:
		if sonuc.size() >= kota:
			break
		if not sonuc.has(takim):
			sonuc.append(takim)
	return sonuc

var _izle_kam: Camera3D
func _turnuva_takimlari() -> void:
	var takimlar: Array = kurulum["t_takimlar"]
	var sinif: String = kurulum.get("t_set", "kilic")
	var C := Dunya.ARENA_MERKEZ
	var n := takimlar.size()
	var atli: bool = kurulum.get("t_cesit", "") == "atli"
	for t in n:
		var tk: Dictionary = takimlar[t]
		var a := PI * 0.5 + TAU * t / n  # takım 0 güneyde (+z), oyuncunun durduğu yer
		var yon_vec := Vector3(cos(a), 0, sin(a))
		var merkez := C + yon_vec * (Dunya.arena_r - 5.5)
		var yan := Vector3(-yon_vec.z, 0, yon_vec.x)
		var bakis := atan2(yon_vec.x, yon_vec.z)  # merkeze bakış
		var uyeler: Array = tk["uyeler"]
		var liste := []
		var adet := uyeler.size() + (1 if t == 0 else 0)
		for j in uyeler.size():
			var u: Dictionary = uyeler[j]
			var asker: Node3D = Atli.olustur(u["model"], t, tk["renk"], u["ad"], float(u["beceri"]), Atli.Tur.HUCUM) if atli else Asker.olustur(u["model"], t, tk["renk"], u["ad"], float(u["beceri"]), sinif)
			if atli and sinif == "mizrak" and not asker.kargili:
				asker.kargi_ver()
			if asker.gorsel != null:
				# Takım rengi tabard ve kalkan: kim kimin takımında, uzaktan belli olsun
				asker.gorsel.gorunum_uygula(0, 1, tk["renk"], (tk["renk"] as Color).lightened(0.45))
			_kok.add_child(asker)
			var sira := j + (1 if t == 0 else 0)
			asker.global_position = merkez + yan * ((sira - (adet - 1) * 0.5) * 1.6) + Vector3(0, 0.1, 0)
			asker.rotation.y = bakis
			liste.append(asker)
		if t == 0:
			oyuncu.global_position = merkez + yan * ((0 - (adet - 1) * 0.5) * 1.6) + Vector3(0, 0.1, 0)
			oyuncu.rotation.y = bakis
			if atli:
				oyuncu.yedek_at_koy(oyuncu.global_position, bakis, tk["renk"])
				oyuncu.ata_bin()
				oyuncu.kamera_modu(true)  # dar alanda at üstünde rakibi görmek için
		if liste.is_empty():
			continue
		var b := Birlik.new()
		b.takim = t
		if atli:
			b.tur = "suvari"
		b.sutun = maxi(1, liste.size())
		b.aralik = 1.6
		_kok.add_child(b)
		b.kur(liste, merkez, bakis)
		for x in liste:
			x.global_position = b.yuva_konumu(x.yuva) + Vector3(0, 0.1, 0) if t != 0 else x.global_position
		b.emir = Birlik.Emir.SALDIR
		if t == 0:
			muttefik_birlikleri.append(b)
		else:
			dusman_birlikleri.append(b)

## Turnuvada ayakta kalan takımlar (sırasıyla)
func _turnuva_ayakta() -> Array:
	var l := []
	for s in Savasci.hepsi:
		if s.canli() and not l.has(s.takim):
			l.append(s.takim)
	l.sort()
	return l

## Oyuncu yere düştüyse takım arkadaşını (yoksa herhangi bir savaşçıyı) arkadan izleyen kamera
func _turnuva_izle(delta: float) -> void:
	var hedef: Savasci = null
	for s in Savasci.hepsi:
		if s.canli() and not s.oyuncu_mu and (hedef == null or (s.takim == 0 and hedef.takim != 0)):
			hedef = s
	if hedef == null:
		return
	if _izle_kam == null:
		_izle_kam = Camera3D.new()
		_izle_kam.fov = 65
		_kok.add_child(_izle_kam)
		_izle_kam.global_position = oyuncu.global_position + Vector3(0, 3.0, 0)
		_izle_kam.current = true
		_duyur("Yere düştün. Takımın ayakta kalırsa üst tura geçersin.", 3.5)
	var gp: Vector3 = hedef.govde.global_position
	var arka := (gp - Dunya.ARENA_MERKEZ)
	arka.y = 0.0
	arka = arka.normalized() if arka.length() > 0.5 else Vector3(0, 0, 1)
	var hedef_konum := gp + arka * 4.5 + Vector3(0, 2.6, 0)
	_izle_kam.global_position = _izle_kam.global_position.lerp(hedef_konum, minf(1.0, delta * 2.5))
	_izle_kam.look_at(gp + Vector3(0, 1.2, 0))

# ---------------------------------------------------------------- seyirci ve okçuluk (0.74)

## Seyircinin ilgisi (0..100): isabet, blok ve devirme coşturur, beklemek soğutur.
var seyirci := 0.0
var ok_puani := 0
var ok_hedefleri: Array = []  # [gövde, merkez x, sallanma genliği, çarpan]
var _ok_bekleme := 0.0

func _seyirci_bagla() -> void:
	var s := oyuncu.savasci
	s.isabet_etti.connect(func(h: Savasci, _m): seyirci = minf(100.0, seyirci + (22.0 if h.oldu_mu() else 7.0)))
	s.blokladi.connect(func(_a): seyirci = minf(100.0, seyirci + 3.0))
	s.saldirisi_bloklandi.connect(func(_a): seyirci = minf(100.0, seyirci + 1.0))

func _hedefleri_kur() -> void:
	var C := Dunya.ARENA_MERKEZ
	oyuncu.global_position = C + Vector3(0, 0.1, Dunya.arena_r - 4.0)
	oyuncu.rotation.y = 0.0
	oyuncu.ok_sayisi = Kampanya.Turnuva.OK_HAKKI
	oyuncu.ok_azami = Kampanya.Turnuva.OK_HAKKI
	oyuncu.yay_kus(true)
	var cizgi := MeshInstance3D.new()  # atış çizgisi
	var cz := BoxMesh.new()
	cz.size = Vector3(7.0, 0.04, 0.12)
	cizgi.mesh = cz
	var cb := StandardMaterial3D.new()
	cb.albedo_color = Color("e8dcc0")
	cizgi.material_override = cb
	cizgi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kok.add_child(cizgi)
	cizgi.global_position = C + Vector3(0, 0.03, Dunya.arena_r - 4.6)
	var halkalar := [[0.75, Color("e8dcc0")], [0.5, Color("7a2c25")], [0.24, Color("d6a83a")]]
	for h in [[-5.0, 12.0, 0.0, 1.0], [0.0, 22.0, 0.0, 1.5], [5.0, 30.0, 2.2, 2.0]]:
		var g := StaticBody3D.new()
		g.name = "HedefTahtasi"
		g.set_meta("hedef_tahtasi", true)
		g.set_meta("temas_malzeme", "ahsap")
		_kok.add_child(g)
		g.global_position = C + Vector3(h[0], 1.45, Dunya.arena_r - 4.0 - h[1])
		var sk := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(1.5, 1.5, 0.16)
		sk.shape = bx
		g.add_child(sk)
		for i in halkalar.size():
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = halkalar[i][0]
			cm.bottom_radius = halkalar[i][0]
			cm.height = 0.12
			cm.radial_segments = 20
			cm.rings = 1
			mi.mesh = cm
			var ml := StandardMaterial3D.new()
			ml.albedo_color = halkalar[i][1]
			ml.roughness = 0.95
			mi.material_override = ml
			mi.rotation.x = PI * 0.5
			mi.position.z = 0.02 + i * 0.012
			g.add_child(mi)
		for x in [-0.5, 0.5]:  # ayaklar
			var ay := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.1, 1.5, 0.1)
			ay.mesh = bm
			var am := StandardMaterial3D.new()
			am.albedo_color = Color("5a4028")
			ay.material_override = am
			ay.position = Vector3(x, -0.72, -0.1)
			g.add_child(ay)
		ok_hedefleri.append([g, g.global_position.x, h[2], h[3]])

## Halkaya göre puan: orta 10, kırmızı 7, dış 4; uzak hedef daha değerli.
static func halka_puani(uzaklik: float, carpan: float) -> int:
	return roundi((10 if uzaklik <= 0.24 else (7 if uzaklik <= 0.5 else (4 if uzaklik <= 0.78 else 0))) * carpan)

func hedef_vuruldu(govde: Node3D, nokta: Vector3) -> void:
	for h in ok_hedefleri:
		if h[0] == govde:
			var f: Vector3 = nokta - govde.global_position
			var p := halka_puani(Vector2(f.x, f.y).length(), h[3])
			if p <= 0:
				return
			ok_puani += p
			seyirci = minf(100.0, seyirci + p * 1.6)
			oyuncu.bildir("+%d puan" % p, Tema.ALTIN_ACIK)
			return

func _okculuk_tik(delta: float) -> void:
	# Kimse atış çizgisini geçemez.
	var op := oyuncu.global_position - Dunya.ARENA_MERKEZ
	oyuncu.global_position.x = Dunya.ARENA_MERKEZ.x + clampf(op.x, -3.0, 3.0)
	oyuncu.global_position.z = Dunya.ARENA_MERKEZ.z + maxf(op.z, Dunya.arena_r - 4.0)
	for h in ok_hedefleri:
		if h[2] > 0.0:
			h[0].global_position.x = h[1] + sin(evre_suresi * 0.9) * h[2]
	if oyuncu.ok_sayisi <= 0:
		_ok_bekleme += delta  # son okun hedefe varmasını bekle
	else:
		_ok_bekleme = 0.0
	if _ok_bekleme > 2.0 or evre_suresi > Kampanya.Turnuva.OK_SURE:
		_bitir(Kampanya.Turnuva.ok_siralamasi(Kampanya.turnuva, ok_puani)[0][0] == "Sen" if not Kampanya.turnuva.is_empty() else ok_puani >= 60)

func _birlik_ekle(liste: Array[Birlik], b: Birlik) -> void:
	if b != null:
		liste.append(b)

## Sahaya çıkacak sayılar [müttefik, düşman]: hızlı savaşta sabit, kampanyada gerçek
## ordular telefonun kaldırabileceği toplam sayıya oranla küçültülür.
func _sayilar() -> Array:
	var k: float = Ayarlar.asker_sayisi
	if kurulum.is_empty():
		return [{"piyade": roundi(muttefik_sayisi * k), "okcu": roundi(muttefik_okcu * k), "suvari": roundi(muttefik_atli * k), "atli_okcu": 0},
			{"piyade": roundi(dusman_sayisi * k), "okcu": roundi(dusman_okcu * k), "suvari": roundi(dusman_atli * k), "atli_okcu": roundi(dusman_atli_okcu * k)}]
	var m: Dictionary = kurulum["muttefik"]
	var d: Dictionary = kurulum["dusman"]
	var toplam := 0
	for t in m: toplam += int(m[t])
	for t in d: toplam += int(d[t])
	var sinir := maxf(16.0, round(45.0 * k))
	var f := minf(1.0, sinir / maxf(1.0, toplam))
	var sonuc := []
	for ordu in [m, d]:
		var x := {}
		for t in ["piyade", "okcu", "suvari", "atli_okcu"]:
			var n := int(ordu.get(t, 0))
			x[t] = 0 if n <= 0 else maxi(1, roundi(n * f))
		sonuc.append(x)
	return sonuc

# ---------------------------------------------------------------- takviye (0.79)

## Sahaya sığmayan askerler kampta bekler: [müttefik, düşman] tür -> sayı.
## Her asker aynı sayıda gerçek askeri temsil eder; kayıp oranı bütün katılanlara göre hesaplanır.
var havuz: Array = [{}, {}]
var _havuz_ilk := [0, 0]
var _etkin := [1, 1]
var _takviye_bekle := [0.0, 0.0]
var _takviye_bilgi: Array = [{}, {}]
var takviye_sayisi := [0, 0]
var _cesetler: Array = []
var _dogacak: Array = []  # [takım, tür, sayı]: dalga karelere yayılarak doğar
const KAREDE := 1
var _dogum_ara := 0       # atlı kurmak ağırdır: ardından bir kare boş geçer
var _bekleyen_duyuru := ""
var _takviyede := false   # kadro ve bölük sırası dalgalar boyunca ilerler
var _kadro_sira := {}
var _sinif_payi: Array = [{}, {}]
const TAKVIYE_ESIK := 0.65
const TAKVIYE_ARA := 9.0
const CESET_AZAMI := 45

func havuz_toplam(takim: int) -> int:
	var n := 0
	for t in havuz[takim]:
		n += int(havuz[takim][t])
	return n

## Yedek oranı: küçük savaşta kısa sürsün, büyük savaşta üç katına kadar asker sahaya girsin.
static func yedek_orani(gercek: int, etkin: int) -> float:
	if etkin <= 0 or gercek <= etkin:
		return 0.0
	return minf(clampf(gercek / 200.0, 0.5, 2.0), float(gercek) / etkin - 1.0)

func _takviye_hazirla(m_model: String, d_model: String, m_renk: Color, d_renk: Color, d_ad: String, m_beceri: float, d_beceri: float) -> void:
	havuz = [{}, {}]
	_havuz_ilk = [0, 0]
	_etkin = [maxi(1, muttefik_canli), maxi(1, dusman_canli)]
	_takviye_bekle = [0.0, 0.0]
	takviye_sayisi = [0, 0]
	_cesetler.clear()
	_dogacak.clear()
	_bekleyen_duyuru = ""
	_dogum_ara = 0
	_kadro_sira.clear()
	_sinif_payi = [{}, {}]
	_takviye_bilgi = [{"model": m_model, "renk": m_renk, "ad": "Müttefik", "beceri": m_beceri}, {"model": d_model, "renk": d_renk, "ad": d_ad, "beceri": d_beceri}]
	if kurulum.is_empty() or kurulum.get("turnuva", false) or kurulum.get("egitim", false) or not kurulum.has("dusman"):
		return
	var say := _sayilar()
	var gercek := 0
	var etkin := 0
	for i in 2:
		for t in say[i]:
			gercek += int(kurulum[["muttefik", "dusman"][i]].get(t, 0))
			etkin += int(say[i][t])
	var r := yedek_orani(gercek, etkin)
	for i in 2:
		for t in say[i]:
			# Garnizon çarpışmanın dibinde, saldıran uzakta doğar: denge için garnizonun yedeği yarı yarıya
			var pay := 0.5 if i == 1 and bool(kurulum.get("kusatma", false)) and not Dunya.savunma else 1.0
			var n := mini(roundi(int(say[i][t]) * r * pay), int(kurulum[["muttefik", "dusman"][i]].get(t, 0)) - int(say[i][t]))
			if n > 0:
				havuz[i][t] = n
		_havuz_ilk[i] = havuz_toplam(i)
		uretilen[i] += _havuz_ilk[i]
		_baslangic[i] += _havuz_ilk[i]

## Sahaya girecek kalanlar: kamptaki yedek ve doğum sırasındakiler.
func yedekte(t: int, tur := "") -> int:
	var n := havuz_toplam(t) if tur == "" else int(havuz[t].get(tur, 0))
	for x in _dogacak:
		if x[0] == t and (tur == "" or x[1] == tur):
			n += x[2]
	return n

## Her karede: saf seyrelince kamptan yeni bir dalga gelir.
func _takviye_tik(delta: float) -> void:
	if _bekleyen_duyuru != "" and duyuru_suresi <= 0.0:
		_duyur(_bekleyen_duyuru, 2.0)
		_bekleyen_duyuru = ""
	var gelen := [0, 0]
	for t in 2:
		if havuz_toplam(t) == 0 or _dogacak.any(func(x): return x[0] == t):
			continue
		_takviye_bekle[t] -= delta
		# Oyuncu düştü ve geçecek yaya kalmadı: yedek piyade beklemeden gelir
		var acil: bool = t == 0 and _oyuncu_olum > 1.5 and int(havuz[0].get("piyade", 0)) > 0 and oyuncu.devralinacak() == null
		var canli: int = muttefik_canli if t == 0 else dusman_canli
		if canli > 0 and not acil and (canli > _etkin[t] * TAKVIYE_ESIK or _takviye_bekle[t] > 0.0):
			continue
		var kacan := 0
		for s in Savasci.hepsi:
			if s.takim == t and s.kaciyor:
				kacan += 1
		kacan += muttefik_kacan if t == 0 else dusman_kacan
		if kacan > (_etkin[t] + takviye_sayisi[t]) * 0.5:
			# Bozgunu gören yedekler sahaya girmez
			havuz[t] = {}
			_duyur("Yedeklerimiz bozgunu görüp dağıldı!" if t == 0 else "Düşmanın yedekleri dağıldı!", 2.5)
			continue
		gelen[t] = _dalga(t)
	if gelen[0] + gelen[1] > 0:
		# Ekrandaki duyuru bitince yazılır: gedik ve kapı haberini silmesin
		_bekleyen_duyuru = "İki tarafa da takviye geldi" if gelen[0] > 0 and gelen[1] > 0 else (("Takviye geldi: %d asker" if gelen[0] > 0 else "Düşmana %d kişilik takviye geldi") % maxi(gelen[0], gelen[1]))
		Ses.cal_2d("boru")
	if _dogum_ara > 0:
		_dogum_ara -= 1
	elif not _dogacak.is_empty():
		_dogur()

func _dogur() -> void:
	var x: Array = _dogacak[0]
	var n := mini(KAREDE, x[2])
	x[2] -= n
	if x[2] <= 0:
		_dogacak.pop_front()
	_dogum_ara = 1 if x[1] in ["suvari", "atli_okcu"] else 0
	_takviye_koy(x[0], x[1], n)
	_say()

func _dalga(t: int) -> int:
	_takviye_bekle[t] = TAKVIYE_ARA
	var gelen := 0
	for tur in ["piyade", "okcu", "suvari", "atli_okcu"]:
		var kalan := int(havuz[t].get(tur, 0))
		if kalan <= 0:
			continue
		var n := mini(kalan, maxi(1, ceili(_etkin[t] * 0.4 * kalan / maxf(1.0, havuz_toplam(t)))))
		havuz[t][tur] = kalan - n
		gelen += n
		_dogacak.append([t, tur, n])
	takviye_sayisi[t] += gelen
	return gelen

## Takviyenin sahaya girdiği yer: kendi kampının önü; surların içindekiler ana sokaktan.
func _takviye_yeri(t: int) -> Vector3:
	if Dunya.kusatma != "":
		return Vector3(0, 0, 30.0) if t == Dunya.saldiran() else Vector3(0, 0, (Dunya.IC_Z + 5.0) if Dunya.ic_duzen else Dunya.SUR_Z - 14.0)
	# Düşman kampın önüne yığıldıysa takviye boş kanattan girer
	var z := 32.0 if t == 0 else -32.0
	var en := Vector3(0, 0, z)
	var en_az := 1 << 20
	for x in [0.0, 24.0, -24.0]:
		var yakin := 0
		for s in Savasci.hepsi:
			if s.takim != t and s.savasiyor() and Vector2(s.govde.global_position.x - x, s.govde.global_position.z - z).length() < 16.0:
				yakin += 1
		if yakin < 3:
			return Vector3(x, 0, z)
		if yakin < en_az:
			en_az = yakin
			en = Vector3(x, 0, z)
	return en

func _takviye_koy(t: int, tur: String, n: int) -> void:
	var b: Dictionary = _takviye_bilgi[t]
	var yer := _takviye_yeri(t) + Vector3(randf_range(-5.0, 5.0) if Dunya.kusatma == "" else randf_range(-2.0, 2.0), 0, 0) + Vector3({"piyade": 0.0, "okcu": 0.0, "suvari": 12.0, "atli_okcu": -12.0}[tur] if Dunya.kusatma == "" else 0.0, 0, 0)
	var yon := 0.0 if yer.z > 0.0 else PI
	var once := Savasci.hepsi.size()
	var yeni: Birlik
	_takviyede = true
	match tur:
		"piyade": yeni = _piyade(t, n, yer, yon, b["model"], b["renk"], b["ad"], b["beceri"])
		"okcu": yeni = _okcular(t, n, yer, yon, b["renk"], b["ad"] + " okçu", b["beceri"] + 0.05)
		"suvari": yeni = _atlilar(t, n, yer, yon, b["model"], b["renk"], b["ad"] + " süvari", b["beceri"], Atli.Tur.HUCUM)
		_: yeni = _atlilar(t, n, yer, yon, b["model"], b["renk"], b["ad"] + " atlı okçu", b["beceri"], Atli.Tur.OKCU)
	_takviyede = false
	for i in range(once, Savasci.hepsi.size()):
		_savasci_hazirla(Savasci.hepsi[i])
	var liste := muttefik_birlikleri if t == 0 else dusman_birlikleri
	var hedef := _katilacak_birlik(liste, yeni)
	if hedef == null:
		_birlik_ekle(liste, yeni)
		yeni.emir = Birlik.Emir.SALDIR if t == 1 else emir
	else:
		hedef.kat(yeni)
	if t == Dunya.saldiran() and tur == "piyade" and Dunya.koc != null and not Dunya.kapi_kirik:
		_koc_ekibini_tamamla(t)

## Aynı türden, yer değiştirebilen birlik; savunmada önce yedek.
func _katilacak_birlik(liste: Array, yeni: Birlik) -> Birlik:
	var en: Birlik = null
	for b in liste:
		if b.tur != yeni.tur or b.sur_hatti or b.has_meta("ickale") or b.has_meta("sur"):
			continue
		if b.tur == "suvari" and not b.uyeler.is_empty() and is_instance_valid(b.uyeler[0]) and is_instance_valid(yeni.uyeler[0]) \
				and b.uyeler[0] is Atli and yeni.uyeler[0] is Atli and b.uyeler[0].tur != yeni.uyeler[0].tur:
			continue
		if en == null or (b.has_meta("ad") and b.get_meta("ad") == "Yedek"):
			en = b
	return en

func _koc_ekibini_tamamla(t: int) -> void:
	var dolu := {}
	var bos: Array = []
	for s in Savasci.hepsi:
		if s.takim == t and s.savasiyor() and s.govde is Asker:
			if s.govde.has_meta("koc"):
				dolu[int(s.govde.get_meta("koc"))] = true
			elif Dunya.taraf(s.govde.global_position) == 0 and not s.govde.has_meta("arac"):
				bos.append(s.govde)
	for i in 4:
		if not dolu.has(i) and not bos.is_empty():
			(bos.pop_back() as Asker).set_meta("koc", i)

func _savasci_hazirla(s: Savasci) -> void:
	s.moral = randf_range(65.0, 90.0)
	if s.takim == 0:
		s.moral = clampf(s.moral + (float(kurulum.get("m_moral", 70.0)) - 70.0) * 0.5 + 3.0 * mini(4, int(kurulum.get("m_komutan", 0))) - 15.0 * float(kurulum.get("m_yorgun", 0.0)), 25.0, 100.0)
	if s.takim == 1 and kurulum.get("pusu", false):
		s.moral -= 25.0  # pusuya düşen düşman dağınık başlar
	if s.takim == 1:
		s.moral -= float(kurulum.get("d_aclik", 0))  # aç garnizon çabuk yılar
		s.zorluk_uygula(zorluk_profili)
	s.oldu.connect(_birisi_oldu)

## Büyük savaşta eski cesetler kalkar: telefonda çizim ve bellek yükü sınırlı kalsın.
func _ceset_ekle(s: Savasci) -> void:
	if s.oyuncu_mu or _havuz_ilk[0] + _havuz_ilk[1] == 0:
		return
	ceset_govde(s.govde)

## Atından düşenin eski gövdesi de (at cesedi) buradan sıraya girer.
func ceset_govde(govde: Node) -> void:
	if _havuz_ilk[0] + _havuz_ilk[1] == 0:
		return
	_cesetler.append(govde)
	while _cesetler.size() > CESET_AZAMI:
		var g = _cesetler.pop_front()
		if is_instance_valid(g):
			if g is Atli and is_instance_valid(g.gorsel):
				g.gorsel.queue_free()  # binicinin görseli düşünce gövdeden ayrılır
			g.queue_free()

## Bölük kompozisyonu: hangi sınıftan kaç asker (ön safta mızrak / kalkan, arkada ağırlar).
const BOLUK := {
	0: [["mizrak", 0.3], ["kilic", 0.45], ["balta", 0.25]],
	1: [["kilic", 0.35], ["balta", 0.3], ["iki_elli", 0.35]],
}

func _siniflar(takim: int, sayi: int) -> Array:
	var l := []
	var boluk: Array = BOLUK[takim]
	if not kurulum.is_empty():
		boluk = kurulum["m_boluk"] if takim == 0 else kurulum["d_boluk"]
	if _takviyede:
		# Azar azar doğanlarda oran birikerek korunur
		var pay: Dictionary = _sinif_payi[takim]
		for i in sayi:
			var en = boluk[0][0]
			for kayit in boluk:
				pay[kayit[0]] = float(pay.get(kayit[0], 0.0)) + float(kayit[1])
				if pay[kayit[0]] > pay.get(en, 0.0):
					en = kayit[0]
			pay[en] -= 1.0
			l.append(en)
		return l
	for kayit in boluk:
		for i in roundi(sayi * kayit[1]):
			l.append(kayit[0])
	while l.size() < sayi:
		l.append("kilic")
	l.resize(sayi)
	return l

## Kültür ve rütbe görünüşü: takım -> [kültür, ortalama kademe (0-2), ikinci renk]
var _kiyafet := {}

func _giydir(g: AskerGorsel, takim: int, renk: Color) -> void:
	if g == null or not _kiyafet.has(takim):
		return
	var k: Array = _kiyafet[takim]
	g.gorunum_uygula(k[0], Kiyafet.rutbe_sec(k[1]), renk, k[2])

const Birlikler := preload("res://kod/kampanya/birlikler.gd")

## Yaya düzeni: mızraklılar öne, iki elli ağırlar arkaya. Döner: [[er, silah], ...]
func _yaya_sirasi(takim: int, sayi: int) -> Array:
	var siniflar := _siniflar(takim, sayi)
	var l: Array = []
	var kadrolu := false
	for i in sayi:
		var er := _kadro_eri(takim, "piyade", i, sayi)
		var silah: String = Birlikler.LISTE[er[0]][4] if er[0] != "" else ""
		kadrolu = kadrolu or er[0] != ""
		l.append([er, silah if silah != "" else siniflar[i]])
	if kadrolu:
		var sira := {"mizrak": 0, "kilic": 1, "topuz": 1, "balta": 2, "iki_elli": 3}
		l.sort_custom(func(a, b): return sira.get(a[1], 1) < sira.get(b[1], 1))
	return l

## Kampanya kadrosundan i. askerin birliği: [kimlik, gazi mi]. Karma askerde kimlik boştur.
func _kadro_eri(takim: int, tur: String, i: int, sayi: int) -> Array:
	if takim != 0 or bool(kurulum.get("turnuva", false)) or not kurulum.has("m_kadro"):
		return ["", false]
	var l: Array = kurulum["m_kadro"].get(tur, [])
	if l.is_empty():
		return ["", false]
	if _takviyede:
		_kadro_sira[tur] = int(_kadro_sira.get(tur, -1)) + 1
		return l[int(_kadro_sira[tur]) % l.size()]
	return l[i * l.size() / sayi]

## Sahneye eklenmeden önce çağrılır: can _ready'de azami candan kurulur.
func _kadro_uygula(s: Savasci, er: Array) -> void:
	if er[0] == "":
		return
	s.tur_adi = Birlikler.ad(er[0]) + (" (gazi)" if er[1] else "")
	s.azami_can += float(Birlikler.LISTE[er[0]][5]) + (12.0 if er[1] else 0.0)

## Kaptan, okçubaşı ve süvari başı yoldaşların askere kattığı beceri
func _dal(takim: int, dal: String) -> float:
	return float((kurulum.get("m_dal", {}) as Dictionary).get(dal, 0.0)) if takim == 0 else 0.0

func _kadro_becerisi(er: Array) -> float:
	return (float(Birlikler.LISTE[er[0]][6]) if er[0] != "" else 0.0) + (0.04 if er[1] else 0.0)

func _kadro_giydir(g: AskerGorsel, takim: int, renk: Color, er: Array) -> void:
	if er[0] == "" or g == null or not _kiyafet.has(takim):
		_giydir(g, takim, renk)
		return
	g.gorunum_uygula(Birlikler.kultur(er[0]), Birlikler.kademe(er[0]), renk, _kiyafet[takim][2])

func _piyade(takim: int, sayi: int, merkez: Vector3, yon: float, model: String, renk: Color, ad: String, beceri: float) -> Birlik:
	if sayi <= 0:
		return null
	var b := Birlik.new()
	b.takim = takim
	b.sutun = clampi(ceili(sqrt(sayi * 1.8)), 6, 16)
	_kok.add_child(b)
	var liste := []
	var dizi := _yaya_sirasi(takim, sayi)
	for i in sayi:
		var er: Array = dizi[i][0]
		var silah: String = dizi[i][1]
		var a := Asker.olustur(model, takim, renk, "%s %d" % [ad, i + 1], beceri + _kadro_becerisi(er) + _dal(takim, "piyade"), silah)
		_kadro_uygula(a.savasci, er)
		if takim == 1 and not kurulum.get("turnuva", false) and not kurulum.is_empty():
			var alan := Birlikler.alan_adi(int(kurulum.get("d_kultur", -1)), "piyade", silah, i if not _takviyede else randi() % 8)
			if alan != "":
				a.savasci.tur_adi = alan
		_kadro_giydir(a.gorsel, takim, renk, er)
		_kok.add_child(a)
		liste.append(a)
	b.kur(liste, merkez, yon)
	for a in liste:
		a.global_position = Dunya.zemine(b.yuva_konumu(a.yuva) + Vector3(randf_range(-0.2, 0.2), 0.1, randf_range(-0.2, 0.2)))
		a.rotation.y = yon
	return b

func _atlilar(takim: int, sayi: int, merkez: Vector3, yon: float, model: String, renk: Color, ad: String, beceri: float, tur: int) -> Birlik:
	if sayi <= 0:
		return null
	var b := Birlik.new()
	b.takim = takim
	b.tur = "suvari"
	b.sutun = clampi(sayi, 1, 16)
	b.aralik = 3.2
	_kok.add_child(b)
	var liste := []
	var dal := "atli_okcu" if tur == Atli.Tur.OKCU else "suvari"
	var uzman := 0
	if takim == 0 and kurulum.has("uzman"):
		var mevcut := maxi(1, int(kurulum.muttefik[dal]))
		uzman = clampi(roundi(float(kurulum.uzman[dal]) * sayi / mevcut), 0, sayi)
	for i in sayi:
		var er := _kadro_eri(takim, dal, i, sayi)
		var a := Atli.olustur(model, takim, renk, "%s %d" % [ad, i + 1], beceri + _kadro_becerisi(er) + _dal(takim, "atli"), tur)
		if takim == 0:
			a.sadak = float(kurulum.get("m_ok", 1.0))
		_kadro_uygula(a.savasci, er)
		if er[0] == "" and uzman > 0:
			uzman -= 1
			a.savasci.tur_adi = Kampanya.UZMAN_AD[dal]
			if tur == Atli.Tur.OKCU:
				a.isabet = minf(1.0, a.isabet + 0.15)
			else:
				a.savasci.azami_can += 20.0
		_kadro_giydir(a.gorsel, takim, renk, er)
		_kok.add_child(a)
		liste.append(a)
	b.kur(liste, merkez, yon)
	for a in liste:
		a.global_position = Dunya.zemine(b.yuva_konumu(a.yuva) + Vector3(0, 0.1, 0), 0.2)
		a.rotation.y = yon
	return b

func _okcular(takim: int, sayi: int, merkez: Vector3, yon: float, renk: Color, ad: String, beceri: float) -> Birlik:
	if sayi <= 0:
		return null
	var b := Birlik.new()
	b.takim = takim
	b.okcu_birligi = true
	b.tur = "okcu"
	b.sutun = sayi if sayi <= 18 else 18
	b.aralik = 2.6
	_kok.add_child(b)
	var liste := []
	for i in sayi:
		var er := _kadro_eri(takim, "okcu", i, sayi)
		var o := Okcu.olustur(takim, renk, "%s %d" % [ad, i + 1], beceri + _kadro_becerisi(er) + _dal(takim, "okcu"))
		_kadro_uygula(o.savasci, er)
		if takim == 0:
			o.sadak = float(kurulum.get("m_ok", 1.0))
		_kadro_giydir(o.gorsel, takim, renk, er)
		_kok.add_child(o)
		liste.append(o)
	b.kur(liste, merkez, yon)
	for o in liste:
		o.global_position = Dunya.zemine(b.yuva_konumu(o.yuva) + Vector3(randf_range(-0.3, 0.3), 0.1, randf_range(-0.3, 0.3)))
		o.rotation.y = yon
	return b

# ---------------------------------------------------------------- düşman komutanı

## Düşmanın savaş planı: 0 hücum, 1 savunma (kalkan duvarında bekler), 2 kanat (süvari bekler, sonra dolanır).
var dusman_plani := 0
const Zeka := preload("res://kod/oyun/komutan_zekasi.gd")
## Kampanyadaki düşman komutanının kişiliği; yoksa null ve genel komutan çalışır.
var zeka: Zeka = null
var _komuta_sayac := 0.0

## Açık arazi komutanı: aynı türden iki karar arasında beklenen süre (sn).
## Komutan bu sürede fikir değiştirmez; askerler emirler arasında gidip gelmez.
const KARAR_BEKLEMESI := 4.0
## Okçulara bu mesafeye giren atlı (veya kanada dolanan süvari hedefi) tehdittir.
const KORUMA_ATLI := 20.0
## Okçulara bu mesafeye giren yaya tehdittir.
const KORUMA_YAYA := 9.0
## Tehdit bu mesafenin dışına çekilince koruyan piyade yeniden ilerler.
const KORUMA_BITIS := 26.0
## Karar türü -> son kararın evre_suresi değeri.
var _son_karar := {}

func _acik_arazi() -> bool:
	return not kurulum.get("kusatma", false) and not kurulum.get("turnuva", false) and not kurulum.has("t_takimlar")

## Bu türden karar verilebilir mi? (bekleme süresi doldu mu)
func karar_hazir(tur: String) -> bool:
	return evre_suresi - float(_son_karar.get(tur, -INF)) >= KARAR_BEKLEMESI * float(zorluk_profili.get("tepki", 1.0))

func _karar_ver(tur: String) -> void:
	_son_karar[tur] = evre_suresi

## Oyuncu tarafının bir noktaya en yakın atlı ve yaya mesafesi, ayrıca
## kanada dolanan süvarisinin hedefi o noktaya yakın mı. Tek geçiş: mobil için ucuz.
func komutan_tehdidi(nokta: Vector3) -> Dictionary:
	var atli := INF
	var yaya := INF
	for s in Savasci.hepsi:
		if s.takim != 0 or not s.savasiyor():
			continue
		var d := Vector2(s.govde.global_position.x - nokta.x, s.govde.global_position.z - nokta.z).length()
		if s.binek_canli():
			atli = minf(atli, d)
		else:
			yaya = minf(yaya, d)
	var kanat := false
	for b in muttefik_birlikleri:
		if b.kanat and b._canli_sayisi() > 0 and Vector2(b.merkez.x - nokta.x, b.merkez.z - nokta.z).length() < KORUMA_ATLI:
			kanat = true
	return {"atli": atli, "yaya": yaya, "kanat": kanat}

func _canli_birlik(liste: Array, t: String) -> Birlik:
	var en: Birlik = null
	for b in liste:
		if b.tur == t and b._canli_sayisi() > 0 and (en == null or b._canli_sayisi() > en._canli_sayisi()):
			en = b
	return en

## Okçular tehdit altındaysa en kalabalık piyade önlerinde kalkan duvarı kurar;
## tehdit uzaklaşınca yeniden ilerler. Kararlar arasında bekleme süresi vardır.
func _okculari_koru(yakin := INF) -> void:
	var okcular := _canli_birlik(dusman_birlikleri, "okcu")
	# Yedek kol çağrılmaz; mevzi tutan komutanın safı yerinden ayrılmaz (okçular zaten arkasındadır)
	var piyade := _canli_birlik(dusman_birlikleri.filter(func(b): return not b.has_meta("yedek")), "piyade")
	if okcular == null or piyade == null or (zeka != null and zeka.mevzide(piyade)):
		return
	var t := komutan_tehdidi(okcular.canli_merkez())
	var tehdit: bool = t.kanat or t.atli < KORUMA_ATLI * float(zorluk_profili.get("tehdit", 1.0)) or t.yaya < KORUMA_YAYA * float(zorluk_profili.get("tehdit", 1.0))
	if piyade.korunan == null:
		if zeka != null and yakin < 7.0:
			return  # göğüs göğüse gelmiş saf arkasını dönüp çekilmez
		if tehdit and karar_hazir("koru"):
			_karar_ver("koru")
			piyade.okcu_koru(okcular)
			_duyur("Düşman piyadesi okçularını korumaya çekiliyor!", 2.0)
	elif piyade.korunan == okcular and minf(t.atli, t.yaya) > KORUMA_BITIS * float(zorluk_profili.get("tehdit", 1.0)) and not t.kanat and karar_hazir("koru"):
		_karar_ver("koru")
		piyade.emir_ver(Birlik.Emir.ILERLE)

## Bekleyen süvari tehdide göre davranır: okçulara atlı gelirse karşı hücum,
## piyade çarpışınca (ya da süre dolunca) oyuncu süvarisinden uzak kanattan dolanır.
func _suvari_karari(yakin: float) -> void:
	var okcular := _canli_birlik(dusman_birlikleri, "okcu")
	var ok_tehdit := {}
	if okcular != null:
		ok_tehdit = komutan_tehdidi(okcular.canli_merkez())
	for b in _dusman_grubu("suvari"):
		if b.emir != Birlik.Emir.TUT or b.kanat or b._canli_sayisi() == 0:
			continue
		if not ok_tehdit.is_empty() and ok_tehdit.atli < KORUMA_ATLI * float(zorluk_profili.get("tehdit", 1.0)) and karar_hazir("suvari"):
			_karar_ver("suvari")
			b.emir_ver(Birlik.Emir.SALDIR)
			_duyur("Düşman süvarisi okçularını korumak için atılıyor!", 2.0)
			continue
		var bekle := 6.0 if dusman_plani == 2 else 12.0
		if (yakin < 9.0 or evre_suresi > bekle) and karar_hazir("suvari"):
			_karar_ver("suvari")
			b.kanada_git(kanat_hedefi(b.canli_merkez()))
			_duyur("Düşman süvarisi kanattan dolaşıyor!", 2.0)

## Düşman süvarisinin dolanacağı nokta: oyuncu ordusunun, oyuncu süvarisinin
## olmadığı yanı. Korumasız yaya okçular varsa onların yanı hedef alınır.
func kanat_hedefi(suvari: Vector3) -> Vector3:
	var merkez := Vector3.ZERO
	var n := 0
	var atli := Vector3.ZERO
	var na := 0
	for s in Savasci.hepsi:
		if s.takim != 0 or not s.savasiyor():
			continue
		var p: Vector3 = s.govde.global_position
		if s.binek_canli():
			atli += p
			na += 1
		else:
			merkez += p
			n += 1
	if n == 0:
		return suvari
	merkez /= n
	merkez.y = 0
	var hedef := merkez
	var ok := _canli_birlik(muttefik_birlikleri, "okcu")
	if ok != null and not muttefik_birlikleri.any(func(m): return m.korunan == ok):
		hedef = ok.canli_merkez()
	var ileri := merkez - suvari
	ileri.y = 0
	ileri = ileri.normalized() if ileri.length_squared() > 0.1 else Vector3.BACK
	var yan := ileri.cross(Vector3.UP)
	var taraf := signf((suvari - merkez).dot(yan))
	if na > 0:
		taraf = -signf((atli / na - merkez).dot(yan))  # oyuncu süvarisinin öbür yanı
	if taraf == 0.0:
		taraf = 1.0
	return hedef + yan * taraf * 16.0 - ileri * 2.0

## Oyuncuya gösterilebilen düşman birlikleri: pusudaki kol ortaya çıkana kadar yoktur.
func gorunen_dusman() -> Array:
	return dusman_birlikleri.filter(func(b): return not b.has_meta("gizli"))

func _ordulari_kur(m: Dictionary, d: Dictionary, turnuva: bool, m_model: String, d_model: String, m_renk: Color, d_renk: Color, d_ad: String, m_beceri: float, d_beceri: float) -> void:
	_birlik_ekle(muttefik_birlikleri, _piyade(0, m["piyade"], Vector3(0, 0, 14), 0.0, m_model, m_renk, "Müttefik", m_beceri))
	_birlik_ekle(muttefik_birlikleri, _okcular(0, m["okcu"], Vector3(0, 0, 21), 0.0, m_renk, "Müttefik okçu", m_beceri + 0.05))
	var kusatma: bool = kurulum.get("kusatma", false)
	if kusatma:
		KusatmaAraci.onarim_carpani = float(kurulum.get("m_onarim", 1.0))
		# Garnizon: yarısı sur tepesinde, yarısı kapının ardında
		var ust := mini(Birlik.SUR_KAPASITE, ceili(d["piyade"] * 0.5))
		var sp := _piyade(1, ust, Vector3(0, 0, Dunya.SUR_Z + 0.8), PI, d_model, d_renk, d_ad + " sur", d_beceri)
		if sp != null:
			sp.sutun = maxi(1, ust)
			sp.aralik = 2.4
			sp.kur(sp.uyeler, sp.merkez, PI)
			sp.set_meta("sur", true)
			sp.sur_hatti = true
			for a in sp.uyeler:
				a.global_position = sp.yuva_konumu(a.yuva) + Vector3(0, Dunya.SUR_H + 0.3, 0)
		_birlik_ekle(dusman_birlikleri, sp)
		# Son savunma: garnizonun küçük bir bölümü iç kapının ardında bekler
		var son_saf := clampi(int(d["piyade"] * 0.2), 3, 10) if Dunya.ic_duzen and d["piyade"] >= 10 else 0
		if son_saf > 0:
			var ik := _piyade(1, son_saf, Vector3(0, 0, Dunya.IC_Z - 6.0), PI, d_model, d_renk, d_ad + " muhafız", d_beceri + 0.08)
			if ik != null:
				ik.set_meta("ickale", true)
				ik.emir = Birlik.Emir.TUT
			_birlik_ekle(dusman_birlikleri, ik)
		var ip := _piyade(1, d["piyade"] - ust - son_saf, Vector3(0, 0, Dunya.SUR_Z - 7.0), PI, d_model, d_renk, d_ad, d_beceri)
		_birlik_ekle(dusman_birlikleri, ip)
		# Koçbaşı ekibi: ilk dört müttefik piyade
		var say_koc := 0
		for b in muttefik_birlikleri:
			if b.tur != "piyade":
				continue
			for a in b.uyeler:
				if say_koc < 4 and a is Asker:
					a.set_meta("koc", say_koc)
					say_koc += 1
	else:
		var dp := _piyade(1, d["piyade"], Vector3(0, 0, -1.0 if turnuva else -14.0), PI, d_model, d_renk, d_ad, d_beceri)
		if dp != null:
			dp.emir = Birlik.Emir.SALDIR if turnuva else Birlik.Emir.ILERLE
		_birlik_ekle(dusman_birlikleri, dp)
	var sayi: int = mini(d["okcu"], Birlik.SUR_KAPASITE) if kusatma else d["okcu"]
	var dok := _okcular(1, sayi, Vector3(0, 0, Dunya.SUR_Z - 0.6 if kusatma else -21.0), PI, d_renk, d_ad + " okçu", d_beceri + 0.1)
	if dok != null and kusatma:
		dok.sur_hatti = true
		for o in dok.uyeler:
			o.global_position = dok.yuva_konumu(o.yuva) + Vector3.UP * (Dunya.SUR_H + 0.3)
	_birlik_ekle(dusman_birlikleri, dok)
	if kusatma and d["okcu"] > sayi:
		var yedek := _okcular(1, d["okcu"] - sayi, Vector3(0, 0, Dunya.SUR_Z - 13.0), PI, d_renk, d_ad + " yedek okçu", d_beceri + 0.1)
		yedek.sutun = 16 if not Dunya.ic_duzen else 5  # evlerin arasında, ana sokakta
		for o in yedek.uyeler:
			o.global_position = yedek.yuva_konumu(o.yuva) + Vector3.UP * 0.1
		_birlik_ekle(dusman_birlikleri, yedek)
	# Süvari kanatları
	_birlik_ekle(muttefik_birlikleri, _atlilar(0, m["suvari"], Vector3(16, 0, 17), 0.0, m_model, m_renk, "Müttefik süvari", m_beceri + 0.05, Atli.Tur.HUCUM))
	_birlik_ekle(muttefik_birlikleri, _atlilar(0, m["atli_okcu"], Vector3(-16, 0, 18), 0.0, m_model, m_renk, "Müttefik atlı okçu", m_beceri + 0.05, Atli.Tur.OKCU))
	var da := _atlilar(1, d["suvari"], Vector3(-17, 0, -18), PI, d_model, d_renk, d_ad + " süvari", d_beceri, Atli.Tur.HUCUM)
	if da != null:
		da.emir = Birlik.Emir.SALDIR
	_birlik_ekle(dusman_birlikleri, da)
	var dao := _atlilar(1, d["atli_okcu"], Vector3(18, 0, -22), PI, d_model, d_renk, d_ad + " atlı okçu", d_beceri, Atli.Tur.OKCU)
	if dao != null:
		dao.emir = Birlik.Emir.SALDIR
	_birlik_ekle(dusman_birlikleri, dao)
	if not kusatma and not turnuva:
		_dizilisi_ac(muttefik_birlikleri, 1.0)
		_dizilisi_ac(dusman_birlikleri, -1.0)

## Büyük ordularda saflar derinleşir: okçu piyadenin arkasına, süvari kanadın dışına kayar.
## Küçük ordularda çakışma olmadığından kimse yerinden oynamaz. isaret: müttefik 1, düşman -1.
func _dizilisi_ac(liste: Array, isaret: float) -> void:
	var yayalar: Array = []
	for asama in ["piyade", "okcu", "suvari"]:
		for b in liste:
			if b.tur != asama:
				continue
			if asama == "suvari" and b.uyeler.size() > 10:
				b.sutun = 7
				b.sira_araligi = 3.2
			elif asama == "okcu" and b.uyeler.size() > 18:
				b.sutun = 12
			var k := _birlik_kutusu(b, isaret)
			var once := b.merkez as Vector3
			if asama == "okcu":
				for y in yayalar:
					b.merkez.z += isaret * maxf(0.0, y.end.y + 2.2 - k.position.y)
					k = _birlik_kutusu(b, isaret)
			elif asama == "suvari":
				var yan := 1.0 if b.merkez.x >= 0.0 else -1.0
				var ic := k.position.x if yan > 0.0 else -k.end.x
				var gerek := ic
				for y in yayalar:
					if y.position.y < k.end.y + 2.8 and y.end.y > k.position.y - 2.8:
						gerek = maxf(gerek, maxf(y.end.x, -y.position.x) + 2.8)
				if gerek + k.size.x > 38.0:
					# Kanatta yer yok: arkada bekler
					for y in yayalar:
						b.merkez.z += isaret * maxf(0.0, y.end.y + 2.8 - _birlik_kutusu(b, isaret).position.y)
					b.merkez.z -= isaret * maxf(0.0, _birlik_kutusu(b, isaret).end.y - 33.5)
				else:
					b.merkez.x += yan * (gerek - ic)
			if asama != "suvari":
				yayalar.append(_birlik_kutusu(b, isaret))
				# Derin kol cepheye doğru uzar, kampın çadırlarına girmez
				b.merkez.z -= isaret * maxf(0.0, _birlik_kutusu(b, isaret).end.y - 33.5)
			if b.merkez != once or b.sira_araligi == 3.2 or b.sutun == 12:
				for a in b.uyeler:
					a.global_position = Dunya.zemine(b.yuva_konumu(a.yuva) + Vector3.UP * 0.1, 0.2)
					a.reset_physics_interpolation()

## x: sağ-sol, y: kendi kampına doğru derinlik.
func _birlik_kutusu(b: Birlik, isaret: float) -> Rect2:
	var k := Rect2(b.merkez.x, b.merkez.z * isaret, 0, 0)
	for i in b.uyeler.size():
		var p := b.yuva_konumu(b.uyeler[i].yuva)
		k = k.expand(Vector2(p.x, p.z * isaret)) if i > 0 else Rect2(p.x, p.z * isaret, 0, 0)
	return k

## Savunma (0.78): piyade sol sur, sağ sur, kapı ve yedek olarak dört bölüğe ayrılır; düşman dışarıdadır.
func _savunma_kur(m: Dictionary, d: Dictionary, m_model: String, d_model: String, m_renk: Color, d_renk: Color, d_ad: String, m_beceri: float, d_beceri: float) -> void:
	var p := int(m["piyade"])
	var sk: Dictionary = kurulum.get("sektor", {})
	var sol := mini(16, roundi(p * float(sk.get("sol", 0.3))))
	var sag := mini(16, roundi(p * float(sk.get("sag", 0.3))))
	var kapi := mini(p - sol - sag, roundi(p * float(sk.get("kapi", 0.2))))
	for x in [["Sol sur", sol, 1], ["Sağ sur", sag, -1]]:  # içeriden bakana göre: sol, +x yanı
		var b := _piyade(0, x[1], Vector3(0, 0, Dunya.SUR_Z + 0.8), PI, m_model, m_renk, x[0], m_beceri)
		if b == null:
			continue
		b.sur_yani = x[2]
		b.sur_hatti = true
		b.set_meta("ad", x[0])
		for a in b.uyeler:
			a.global_position = b.yuva_konumu(a.yuva) + Vector3(0, Dunya.SUR_H + 0.3, 0)
		_birlik_ekle(muttefik_birlikleri, b)
	for x in [["Kapı", kapi, -5.0], ["Yedek", p - sol - sag - kapi, -9.5]]:
		var b := _piyade(0, x[1], Vector3(0, 0, Dunya.SUR_Z + x[2]), PI, m_model, m_renk, x[0], m_beceri)
		if b != null:
			b.set_meta("ad", x[0])
			b.set_meta("garnizon", Garnizon.YEDEK)
			if x[0] == "Kapı":
				b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
		_birlik_ekle(muttefik_birlikleri, b)
	var ok := mini(int(m["okcu"]), Birlik.SUR_KAPASITE)
	var mo := _okcular(0, ok, Vector3(0, 0, Dunya.SUR_Z - 0.6), PI, m_renk, "Okçu", m_beceri + 0.1)
	if mo != null:
		mo.sur_hatti = true
		for o in mo.uyeler:
			o.global_position = mo.yuva_konumu(o.yuva) + Vector3.UP * (Dunya.SUR_H + 0.3)
	_birlik_ekle(muttefik_birlikleri, mo)
	oyuncu.global_position = Vector3(10.0, Dunya.SUR_H + 0.2, Dunya.SUR_Z - 1.0)
	oyuncu.rotation.y = PI
	if is_instance_valid(oyuncu.at):
		oyuncu.at.global_position = Vector3(4.5, 0.0, Dunya.SUR_Z - 9.0)
	KusatmaAraci.onarim_carpani = 1.0
	var dp := _piyade(1, d["piyade"], Vector3(0, 0, 14), 0.0, d_model, d_renk, d_ad, d_beceri)
	if dp != null:
		for i in mini(4, dp.uyeler.size()):
			dp.uyeler[i].set_meta("koc", i)
	_birlik_ekle(dusman_birlikleri, dp)
	_birlik_ekle(dusman_birlikleri, _okcular(1, d["okcu"], Vector3(0, 0, 0), 0.0, d_renk, d_ad + " okçu", d_beceri + 0.05))

## Kuşatan düşman: araçlar yol açana ya da sabrı tükenene kadar bekler, sonra hücuma kalkar.
const YAG_ARA := 9.0
var yag_kalan := 4
var _yag_bekle := 0.0

## Kapı üstündeki kazanlar: koçbaşı kapıya dayanınca ekibinin üstüne dökülür.
func _kizgin_yag(delta: float) -> void:
	_yag_bekle -= delta
	if yag_kalan <= 0 or _yag_bekle > 0.0 or Dunya.kapi_kirik or Dunya.koc == null or Dunya.koc_kapiya() > 0.5:
		return
	if not muttefik_birlikleri.any(func(b): return b.has_meta("ad") and b._canli_sayisi() > 0):
		return
	var agiz := Vector3(0, 0, Dunya.SUR_Z + 4.0)
	var vurulan := 0
	for s in Savasci.hepsi.duplicate():
		if s.takim == 1 and s.savasiyor() and s.govde.global_position.y < 2.0 and Vector2(s.govde.global_position.x - agiz.x, s.govde.global_position.z - agiz.z).length() < 4.2:
			s.darbe_al(null, 55.0, 1.0)
			vurulan += 1
	if vurulan > 0:
		yag_kalan -= 1
		_yag_bekle = YAG_ARA
		Ses.cal("temas_tahta", agiz, 2.0, 0.5)
		_duyur("Kızgın yağ döküldü! Kalan kazan: %d" % yag_kalan, 2.0)

## Oyuncu elle emir vermediyse bölükler gediğe ve kapıya kendiliğinden koşar.
func _savunma_karari() -> void:
	var iceride: Array[Vector3] = []
	var surda := 0
	for s in Savasci.hepsi:
		if s.takim == 1 and s.savasiyor() and Dunya.taraf(s.govde.global_position) >= 2:
			iceride.append(s.govde.global_position)
		elif s.takim == 1 and s.savasiyor() and s.govde.global_position.y > 3.0:
			surda += 1
	var acik: bool = Dunya.kapi_kirik or Dunya.gedik
	for b in muttefik_birlikleri:
		if b.tur != "piyade" or not b.has_meta("ad") or b.has_meta("elle") or b._canli_sayisi() == 0:
			continue
		if b.sur_hatti:
			# Sur bölüğü ancak kendi yanında tırmanan yoksa ve içeri girilmişse aşağı iner
			if iceride.size() < 2:
				continue
			var yan: float = b.sur_yani
			if Savasci.hepsi.any(func(s): return s.takim == 1 and s.savasiyor() and s.govde.global_position.x * yan > 5.0 and s.govde.global_position.z > Dunya.SUR_Z - 1.0 and (s.govde.global_position.y > 0.6 or absf(s.govde.global_position.x * yan - 13.0) < 3.0)):
				continue
			b.sur_hatti = false
			b.merkez = Vector3(yan * 7.0, 0, Dunya.SUR_Z - 8.0)
			b.yuvalari_sik()
			b.emir_ver(Birlik.Emir.SALDIR)
			_duyur("%s bölüğü sokağa iniyor!" % b.get_meta("ad"), 2.0)
		elif not iceride.is_empty():
			if b.emir != Birlik.Emir.SALDIR:
				b.emir_ver(Birlik.Emir.SALDIR)
				b.duzen_ver(Birlik.Duzen.SAF)
		elif surda >= 2 and b.get_meta("ad") == "Yedek" and not acik:
			if b.emir != Birlik.Emir.SALDIR:  # merdivenlerden sura destek
				b.emir_ver(Birlik.Emir.SALDIR)
				b.duzen_ver(Birlik.Duzen.SAF)
				_duyur("Yedek surlara çıkıyor!", 2.0)
		elif acik:
			var x: float = 0.0 if Dunya.kapi_kirik or Dunya.gedikler.is_empty() else Dunya.gedikler.back()
			b.emir_ver(Birlik.Emir.TUT)
			b.merkez = Vector3(x, 0, Dunya.SUR_Z - (3.6 if b.get_meta("ad") == "Kapı" else 6.0))
			b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)

var hucum_basladi := false
var surdan_in := false   # sura çıkan düşman toplanınca hep birlikte iner
var _surda_bekleme := 0.0

func _surda_toplan() -> void:
	var ust := 0
	var ic := 0
	for s in Savasci.hepsi:
		if s.takim == 1 and s.savasiyor():
			var t := Dunya.taraf(s.govde.global_position)
			ust += int(t == 1)
			ic += int(t >= 2)
	_surda_bekleme = _surda_bekleme + 0.5 if ust > 0 else 0.0
	surdan_in = ic >= 3 or ust >= maxi(4, int(dusman_canli * 0.45)) or _surda_bekleme > 18.0

func _hucum_karari() -> void:
	_surda_toplan()
	if hucum_basladi:
		return
	var yol: bool = Dunya.kapi_kirik or Dunya.gedik or KusatmaAraci.hepsi.any(func(a): return a.tur == "kule" and a.bitti)
	if evre_suresi < 15.0 or not (yol or evre_suresi > 40.0):
		return
	hucum_basladi = true
	for b in _dusman_grubu("piyade"):
		b.emir_ver(Birlik.Emir.SALDIR)
		b.duzen_ver(Birlik.Duzen.SAF)
	_duyur("Düşman surlara yürüyor!", 2.5)
	Ses.cal_2d("boru")

func _dusman_grubu(t: String) -> Array:
	return dusman_birlikleri.filter(func(b): return b.tur == t)

func _plan_sec() -> void:
	karsilama = 0
	_karsila_once.clear()
	_son_karar.clear()
	dusman_plani = randi() % 3
	if kurulum.get("kusatma", false):
		dusman_plani = 3
	if kurulum.get("turnuva", false):
		dusman_plani = 0
	if kurulum.has("t_takimlar"):
		for b in muttefik_birlikleri + dusman_birlikleri:
			b.emir = Birlik.Emir.SALDIR
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--plan="):
			dusman_plani = int(arg.substr(7))
	for b in _dusman_grubu("piyade"):
		match dusman_plani:
			0:
				b.emir = Birlik.Emir.ILERLE
			1:
				b.emir = Birlik.Emir.TUT
				b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
			2:
				b.emir = Birlik.Emir.ILERLE
			3:
				b.emir = Birlik.Emir.TUT
				b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
	for b in _dusman_grubu("suvari"):
		b.emir = Birlik.Emir.TUT if dusman_plani != 0 else Birlik.Emir.SALDIR

func plan_adi() -> String:
	if Dunya.savunma:
		return "Surları tut! Yedeği nereye gerekirse oraya sür."
	if zeka != null:
		return zeka.tanit()
	if kurulum.has("t_takimlar") or kurulum.has("t_cesit"):
		return "%s: %s · %s" % [kurulum.get("tur_adi", "Turnuva"), kurulum["t_aciklama"], kurulum["t_set_adi"]]
	if kurulum.get("turnuva", false):
		return "%s: %s karşında!" % [kurulum.get("tur_adi", "Turnuva"), kurulum.get("dusman_adi", "Rakip")]
	return ["Düşman hücuma geçiyor!", "Düşman kalkan duvarı kurup bekliyor", "Düşman süvarisi geride bekliyor: kanatlara dikkat", "Mancınık sağ suru dövüyor! Koçbaşını koru veya sura tırman." if Dunya.araclar.is_empty() or int(Dunya.araclar.get("agir", 0)) > 0 else ("Araçları koru, koçbaşıyla kapıyı kır ya da sura tırman." if Dunya.koc != null else "Koçbaşın yok, merdivenlerden sura tırman.")][dusman_plani]

## 1.1 toplu hücuma karşılık: ordumuzun çoğu koşarak geliyorsa düşman piyadesi durup kalkan duvarı kurar,
## süvarisi beklemeden hücum eder. Saflar çarpışınca duvar açılır. Atılgan komutan ve kolay zorluklar bunu yapmaz.
const KARSILA_UZAK := 26.0
const KARSILA_SURE := 14.0
var karsilama := 0  # 0 yok, 1 bekliyor, 2 bitti
var _karsila_bas := 0.0
var _karsila_temas := 0.0

func _toplu_hucum() -> bool:
	var hepsi := 0
	var hucumda := 0
	for b in muttefik_birlikleri:
		var c := b._canli_sayisi()
		hepsi += c
		if b.emir == Birlik.Emir.SALDIR or (b.emir == Birlik.Emir.ILERLE and b.ilerleme_carpani >= 1.0):
			hucumda += c
	return hepsi >= 4 and hucumda >= hepsi * 0.6

## Düşman piyadesi ile bizim ayaktaki askerlerin gerçek en yakın mesafesi (birlik merkezi çarpışmada geride kalır)
func _yaya_mesafesi(piyade: Array) -> float:
	var biz := PackedVector3Array()
	for s in Savasci.hepsi:
		if s.takim == 0 and s.savasiyor() and not s.binek_canli():
			biz.append(s.govde.global_position)
	var en := INF
	for b in piyade:
		for u in b.uyeler:
			if is_instance_valid(u) and u.savasci.savasiyor():
				for p in biz:
					en = minf(en, p.distance_squared_to(u.global_position))
	return sqrt(en)

var _karsila_once := {}  # birlik -> [emir, düzen, merkez, yön]

func _hucumu_karsila(yakin: float) -> bool:
	if karsilama == 2:
		return false
	var piyade := _dusman_grubu("piyade").filter(func(b): return b._canli_sayisi() > 0 and not b.has_meta("yedek"))
	if karsilama == 0:
		# Temkinli ve nişancı zaten mevzi tutar, atılgan ve kurnaz bilerek yapmaz; kolay zorlukta düşman ağır davranır
		if (zeka != null and zeka.tip in ["atilgan", "kurnaz", "temkinli", "nisanci"]) or float(zorluk_profili.get("tepki", 1.0)) > 1.05:
			return false
		if piyade.is_empty() or yakin > KARSILA_UZAK or piyade.any(func(b): return b.korunan != null) or not _toplu_hucum() or _yaya_mesafesi(piyade) < 7.0:
			return false
		karsilama = 1
		_karsila_bas = evre_suresi
		_karsila_temas = 0.0
		_karsila_once.clear()
		for b in piyade:
			_karsila_once[b] = [b.emir, b.duzen, b.merkez, b.yon]
			b.emir_ver(Birlik.Emir.TUT)
			b.merkez = b.canli_merkez()
			var d: Savasci = b._en_yakin_dusman()
			if d != null:
				var ara: Vector3 = d.govde.global_position - b.merkez
				b.yon = atan2(-ara.x, -ara.z)
			b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
		if zeka != null and zeka.tip == "kanatci":
			zeka.evre = 1  # piyade karşılarken atlılar yine iki yandan dolanır
			zeka._iki_kanat(true)
		else:
			for b in _dusman_grubu("suvari"):
				b.emir_ver(Birlik.Emir.SALDIR)
		_duyur("Düşman hücumunu karşılamak için saf tutuyor!", 2.2)
		return true
	var ara := _yaya_mesafesi(piyade)
	if ara < 5.0:
		_karsila_temas += 0.5
	if piyade.is_empty() or _karsila_temas >= 4.0 or (_karsila_temas == 0.0 and (evre_suresi - _karsila_bas > KARSILA_SURE or not _toplu_hucum())):
		karsilama = 2
		for b in piyade:
			if _karsila_temas > 0.0 or ara < 9.0:
				b.emir_ver(Birlik.Emir.SALDIR)
				b.duzen_ver(Birlik.Duzen.SAF)
			elif _karsila_once.has(b):  # hücum gelmedi: eski işine döner
				var e: Array = _karsila_once[b]
				b.emir_ver(e[0] if e[0] != Birlik.Emir.SALDIR else Birlik.Emir.ILERLE)
				b.duzen_ver(e[1])
				if e[0] == Birlik.Emir.TUT:
					b.merkez = e[2]
					b.yon = e[3]
		_karsila_once.clear()
		return false
	return true

## Yarım saniyede bir: düşman birliklerine durum gereği emir ver.
func _dusman_komutani() -> void:
	if kurulum.get("egitim", false):
		return
	if Dunya.savunma:
		_hucum_karari()
		_savunma_karari()
		return
	if kurulum.has("t_takimlar"):
		return  # turnuvada herkes kendi başına saldırır
	var piyadeler := _dusman_grubu("piyade")
	# Bizim yayalara en yakın düşman yaya mesafesi
	var yakin := INF
	for s in Savasci.hepsi:
		if s.takim != 0 or not s.savasiyor() or s.binek_canli():
			continue
		for b in piyadeler:
			yakin = minf(yakin, s.govde.global_position.distance_to(b.merkez))
	var acik := _acik_arazi()
	if acik and _hucumu_karsila(yakin):
		return
	if acik:
		_okculari_koru(yakin)
	if acik and zeka != null and zeka.adim(yakin):
		_suvari_karari(yakin)
		return
	var kusatma: bool = dusman_plani == 3 and kurulum.get("kusatma", false)
	var tehdit := kusatma_tehdidi() if kusatma else []
	for b in piyadeler:
		if b.korunan != null or b.has_meta("yedek"):
			continue  # okçu koruması kendi manevrasını yürütür
		if dusman_plani == 1 and b.emir == Birlik.Emir.TUT and (yakin < 9.0 or evre_suresi > 30.0):
			b.emir = Birlik.Emir.ILERLE  # beklemekten vazgeç / üstüne gelene karşı çık
		if dusman_plani == 3:
			# Sur savunması: tepedekiler (sur muhafızları) yerinde kalır; iç garnizon kapıyı tutar
			if b.has_meta("sur"):
				continue
			if b.has_meta("ickale"):
				if Dunya.ic_kapi_kirik and b.emir == Birlik.Emir.TUT and Savasci.hepsi.any(func(x): return x.takim == 0 and x.savasiyor() and Dunya.taraf(x.govde.global_position) == 3):
					b.emir_ver(Birlik.Emir.SALDIR)
				continue
			if kusatma:
				_garnizon_karari(b, tehdit)
			elif Dunya.kapi_kirik and b.emir == Birlik.Emir.TUT and yakin < 14.0:
				b.emir = Birlik.Emir.SALDIR  # sursuz alanda --plan=3 denemesi: eski davranış
			continue
		# İlerlerken okçularımızın menzilindeyse kalkanları kaldır; çarpışmaya yakın saf aç
		if b.emir == Birlik.Emir.ILERLE:
			var okcu_var := muttefik_birlikleri.any(func(m): return m.tur == "okcu" and m._canli_sayisi() > 0)
			var istenen := Birlik.Duzen.KALKAN_DUVARI if okcu_var and yakin > 16.0 else Birlik.Duzen.SAF
			if b.duzen != istenen:
				b.duzen_ver(istenen)
		elif b.emir == Birlik.Emir.SALDIR and b.duzen != Birlik.Duzen.SAF:
			b.duzen_ver(Birlik.Duzen.SAF)
	# Süvari: piyadeler çarpışınca (ya da bir süre sonra) kanattan saldırır
	if acik:
		_suvari_karari(yakin)
		return
	for b in _dusman_grubu("suvari"):
		# Kanat planı: süvari önce geniş bir yay çizip yan tarafa geçer
		if dusman_plani == 2 and b.emir == Birlik.Emir.TUT and evre_suresi > 6.0 and b.get_meta("kanat", false) == false:
			b.set_meta("kanat", true)
			var taraf := -1.0 if b.merkez.x < 0.0 else 1.0
			b.merkez = Vector3(30.0 * taraf, 0, 6.0)
			b.yon = PI * 0.5 * taraf
		if b.emir == Birlik.Emir.TUT and (yakin < 6.0 or evre_suresi > (17.0 if dusman_plani == 2 else 22.0)):
			b.emir = Birlik.Emir.SALDIR
			if dusman_plani == 2:
				_duyur("Düşman süvarisi kanattan saldırıyor!", 2.0)

# ---------------------------------------------------------------- kuşatma garnizonu

## İç garnizonun görevi. YEDEK: kapı sağlamken surun ardında bekler, dışarı çıkmaz.
## GECIT: kapı kırılınca kapının iç ağzını kalkan duvarıyla tutar.
## KARSI_HUCUM: içeri sızan saldırganların üstüne yürür, temizleyince mevziye döner.
enum Garnizon { YEDEK, GECIT, KARSI_HUCUM, GEDIK }
## Kapı kapalıyken iç garnizonun bekleme hattı.
const YEDEK_Z := Dunya.SUR_Z - 7.0
## Kalkan duvarının ön safı: surun iç yüzünün (SUR_Z - 2) hemen ardı; yanları kapı kuleleri örter.
const GECIT_Z := Dunya.SUR_Z - 2.8
## Kalkan duvarının bu kadar gerisine geçen saldırgan içeri sızmış sayılır.
const SIZMA_PAYI := 1.2
## Kapı ağzına bu kadar yakın (surun önünde ya da geçitte) saldırgan kapıyı zorluyor sayılır.
const KAPI_BASKISI := 9.0
## Karşı hücum en az bu kadar sürer; sonra içeride kimse kalmayınca mevziye dönülür.
const KARSI_HUCUM_SURESI := 2.0

func garnizon_durumu(b: Birlik) -> int:
	return int(b.get_meta("garnizon", Garnizon.YEDEK))

## Saldıranların kuşatmadaki durumu: [içeri sızan, kapıyı zorlayan].
## Kapı sağlamken surun ardına inen herkes sızmıştır; kırıkken kalkan duvarının
## gerisine ya da geçidin yanlarına geçen sızmış sayılır. Sur tepesindekiler sayılmaz.
func kusatma_tehdidi() -> Array:
	var sizan := 0
	var kapida := 0
	var agiz := Vector3(0, 0, Dunya.SUR_Z - 2.0)
	var gecit_disi := Dunya.KAPI + 1.0
	for s in Savasci.hepsi:
		if s.takim != 0 or not s.savasiyor():
			continue
		var p: Vector3 = s.govde.global_position
		var t := Dunya.taraf(p)
		if t == 1:
			continue
		if t == 3:
			sizan += 1
		elif t == 2 and (not Dunya.kapi_kirik or p.z < GECIT_Z - SIZMA_PAYI or absf(p.x) > gecit_disi):
			sizan += 1
		elif Dunya.kapi_kirik and Vector2(p.x - agiz.x, p.z - agiz.z).length() < KAPI_BASKISI:
			kapida += 1
	return [sizan, kapida]

## İç garnizon kararı (yarım saniyede bir). Kapı sağlamken asla dışarı yürümez:
## SALDIR emrinde bile askerlerin yolu kapalı kapıda kesilir, hedefleri içeridekilerdir.
func _garnizon_karari(b: Birlik, tehdit: Array) -> void:
	var durum := garnizon_durumu(b)
	var sizan: int = tehdit[0]
	var kapida: int = tehdit[1]
	if not b.has_meta("garnizon"):
		b.set_meta("garnizon", durum)
	var istenen := Garnizon.GECIT if Dunya.kapi_kirik else Garnizon.YEDEK
	if Dunya.gedik and not Dunya.kapi_kirik:
		istenen = Garnizon.GEDIK
	# Tek bir sızan, kapıda baskı sürerken kalkan duvarını bozdurmaz (arka saf ilgilenir).
	if sizan >= 2 or (sizan >= 1 and (kapida == 0 or not Dunya.kapi_kirik)):
		istenen = Garnizon.KARSI_HUCUM
	elif durum == Garnizon.KARSI_HUCUM and (sizan > 0 or evre_suresi - float(b.get_meta("garnizon_t", -INF)) < KARSI_HUCUM_SURESI):
		istenen = Garnizon.KARSI_HUCUM
	if istenen == durum and (durum == Garnizon.KARSI_HUCUM or b.emir == Birlik.Emir.TUT):
		return
	b.set_meta("garnizon", istenen)
	b.set_meta("garnizon_t", evre_suresi)
	if istenen == Garnizon.KARSI_HUCUM:
		b.emir_ver(Birlik.Emir.SALDIR)
		b.duzen_ver(Birlik.Duzen.SAF)
		if durum != Garnizon.KARSI_HUCUM and duyuru_suresi <= 0.0:
			_duyur("Garnizon içeri girenlere karşı hücuma geçti!", 2.0)
		return
	b.emir_ver(Birlik.Emir.TUT)
	b.merkez = Vector3(0, 0, GECIT_Z if istenen == Garnizon.GECIT else YEDEK_Z)
	if istenen == Garnizon.GEDIK:
		b.merkez = Vector3(Dunya.GEDIK if Dunya.gedikler.is_empty() else Dunya.gedikler.back(), 0, Dunya.SUR_Z - 5.0)
	b.yon = PI  # kapıya (+z) bakar
	b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)

## Nara (savaş çığlığı): yakındaki dostların morali yükselir, kaçanlar geri döner,
## yakındaki düşmanlar sarsılır. Bekleme süresi var.
const NARA_BEKLEME := 25.0
var nara_bekleme := 0.0

func nara_at() -> void:
	if nara_bekleme > 0.0 or oyuncu == null or not oyuncu.savasci.canli():
		return
	nara_bekleme = NARA_BEKLEME
	var p := oyuncu.global_position
	var donen := 0
	for s in Savasci.hepsi:
		if not s.canli() or s.oyuncu_mu:
			continue
		var d := s.govde.global_position.distance_to(p)
		if s.takim == oyuncu.savasci.takim and d < 20.0:
			s.moral = clampf(s.moral + 25.0, 0.0, 100.0)
			if s.kaciyor and s.moral >= 35.0:
				s.kaciyor = false
				donen += 1
		elif s.takim != oyuncu.savasci.takim and d < 9.0:
			s.moral_degis(-6.0)
	for b in muttefik_birlikleri:
		b.yuvalari_sik()
	Ses.cal_2d("boru", 2.0)
	Ayarlar.titret(80)
	_duyur("Nara! %d asker geri döndü" % donen if donen > 0 else "Nara! Askerler coştu", 2.0)

## Emir verilecek grup: 0 hepsi, 1 piyade, 2 okçular, 3 süvari.
var secili_grup := 0
## Oyuncu ölünce yerine geçebileceği asker (yoksa null).
var devir_adayi: Asker = null
const GRUPLAR := ["", "piyade", "okcu", "suvari"]
const GRUP_ADLARI := ["Hepsi", "Piyade", "Okçu", "Süvari"]
const EMIR_ADLARI := ["Tut", "İlerle", "Saldır", "Takip", "Çekil", "Toplan", "Yavaş ilerle", "Hızlı ilerle", "Odaklan", "Sol kanat", "Sağ kanat", "Okçu koru", "Mevzi al", "Savun", "Açık ilerle", "Yedek kal", "Ok hattı", "Kuşatma", "Koruma", "Yönel"]

## Paneldeki emir, emir alabilen bölüğe göre yazılır; surdakiler sona kalır.
func _emir_sirasi() -> Array:
	if not Dunya.savunma:
		return muttefik_birlikleri
	return muttefik_birlikleri.filter(func(b): return not b.sur_hatti and b._canli_sayisi() > 0) + muttefik_birlikleri.filter(func(b): return b.sur_hatti)

func grup_ek_emri(g: int) -> int:
	for b in _emir_sirasi():
		if (g == 0 or b.tur == GRUPLAR[g]) and b._canli_sayisi() > 0:
			return b.ek_emir
	return -1


func _secili_birlikler() -> Array:
	if secili_grup == 0:
		return muttefik_birlikleri
	return muttefik_birlikleri.filter(func(b): return b.tur == GRUPLAR[secili_grup])

## Bir grubun şu anki emri (grubun ilk birliğine göre); yoksa -1.
func grup_emri(g: int) -> int:
	if g == 0:
		return emir
	for b in _emir_sirasi():
		if b.tur == GRUPLAR[g]:
			return b.emir
	return -1

## Manevra sırasında iç emir TUT olsa da panelde gerçek görevi göster.
func grup_manevrasi(g: int) -> int:
	if g > 0:
		for b in muttefik_birlikleri:
			if b.tur != GRUPLAR[g]:
				continue
			if b.korunan != null:
				return 2
			if b.kanat:
				return b.get_meta("yon_emri", -1)
	return -1

func grup_gorevi(g: int) -> String:
	var ek := grup_ek_emri(g)
	if ek >= 0 and ek < EMIR_ADLARI.size():
		return EMIR_ADLARI[ek]
	var m := grup_manevrasi(g)
	if m >= 0:
		return ["Sol kanat", "Sağ kanat", "Koruma"][m]
	var e := grup_emri(g)
	return ["Tut", "İlerle", "Saldır", "Takip"][e] if e >= 0 else ""

func grup_duzeni(g: int) -> int:
	# Tümü seçiliyken piyade yoksa okçu düzeni gösterilir.
	var yedek := -1
	for b in muttefik_birlikleri:
		if b.tur == "suvari" or b._canli_sayisi() == 0:
			continue
		if g == 0:
			if b.tur == "piyade":
				return b.duzen
			yedek = b.duzen
		elif b.tur == GRUPLAR[g]:
			return b.duzen
	return yedek

func grup_sec(g: int) -> void:
	secili_grup = g
	if g > 0 and grup_emri(g) < 0:
		_duyur(GRUP_ADLARI[g] + " yok", 1.2)

## Hiç emir almamış piyade, düşman yaklaşınca olduğu yerde kalkan duvarı kurar (1.0.1'de saldırıyordu;
## 1.1 dengesinde yerini tutmak daha iyi). Oyuncunun verdiği emir, düzen ya da seçtiği mevzi bozulmaz.
const KARSILIK_MESAFESI := 16.0

func _emirsiz_karsilik() -> void:
	if Dunya.savunma or kurulum.get("kusatma", false) or kurulum.get("turnuva", false) or kurulum.get("egitim", false):
		return
	var l := muttefik_birlikleri.filter(func(b): return b.tur == "piyade" and not b.emirli and b.emir == Birlik.Emir.TUT and b.duzen == Birlik.Duzen.SAF and b._canli_sayisi() > 0)
	if l.is_empty():
		return
	var d := PackedVector3Array()
	for s in Savasci.hepsi:
		if s.takim != 0 and s.savasiyor():
			d.append(s.govde.global_position)
	for b in l:
		if _dusman_yakin(b, d):
			b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
			_duyur("Askerlerin kalkan duvarı kurdu!", 2.0)

## Önce birliğin kutusuna bakılır: ordular yaklaşırken asker asker ölçülmez.
func _dusman_yakin(b: Birlik, dusman: PackedVector3Array) -> bool:
	var yer := PackedVector3Array()
	for u in b.uyeler:
		if is_instance_valid(u) and u.savasci.canli():
			yer.append(u.global_position)
	if yer.is_empty():
		return false
	var kutu := AABB(yer[0], Vector3.ZERO)
	for p in yer:
		kutu = kutu.expand(p)
	kutu = kutu.grow(KARSILIK_MESAFESI)
	for q in dusman:
		if kutu.has_point(q):
			for p in yer:
				if p.distance_squared_to(q) < KARSILIK_MESAFESI * KARSILIK_MESAFESI:
					return true
	return false

## Oyuncunun seçili gruba emri.
func emir_ver(e: int) -> void:
	if e < 0 or e >= EMIR_ADLARI.size():
		return
	if e >= Birlik.Emir.size():
		ek_emir_ver(e)
		return
	var hedef := _secili_birlikler()
	if Dunya.savunma and e != Birlik.Emir.TUT:
		hedef = hedef.filter(func(b): return not b.sur_hatti)  # surdakiler yerini bırakmaz
		if hedef.is_empty():
			_duyur("Surdakiler yerini bırakmaz.", 1.6)
	if hedef.is_empty():
		return
	if secili_grup == 0:
		emir = e
	if e == Birlik.Emir.SALDIR and savasiyor() and hedef.any(func(b): return b._canli_sayisi() >= 3):
		Ses.nara()
	elif e == Birlik.Emir.TUT and savasiyor() and hedef.any(func(b): return b._canli_sayisi() >= 3):
		Ses.birlik("dur")
	for b in hedef:
		b.emir_ver(e)
		b.emirli = true
		if Dunya.savunma and not b.sur_hatti:
			b.set_meta("elle", true)  # bundan sonra yalnız oyuncuyu dinler
	var kim: String = "" if secili_grup == 0 else GRUP_ADLARI[secili_grup] + ": "
	_duyur(kim + Birlik.emir_adi(e), 1.6)

## Mevcut temel emirleri koruyarak yeni taktik emirlerini uygula.
func ek_emir_ver(e: int) -> void:
	if kurulum.get("turnuva", false) or bitti():
		return
	var hedef := _secili_birlikler().filter(func(b): return b._canli_sayisi() > 0 and not b.sur_hatti)
	if hedef.is_empty():
		if Dunya.savunma and _secili_birlikler().any(func(b): return b._canli_sayisi() > 0):
			_duyur("Surdakiler yerini bırakmaz.", 1.6)
		return
	if e < 4 or e >= EMIR_ADLARI.size():
		return
	if e == 4 and savasiyor():
		Ses.birlik("cekil")
	if e >= 9 and e <= 11:
		taktik_ver(e - 9)
		return
	if not is_instance_valid(oyuncu):
		return
	if e == 17 and not kurulum.get("kusatma", false):
		_duyur("Kuşatma emri yalnız kale savaşında kullanılabilir.")
		return
	if e == 16:
		hedef = hedef.filter(func(b): return b.tur == "okcu")
		if hedef.is_empty():
			_duyur("Ok hattı için okçu seç.")
			return
	var odak: Savasci
	if e == 8:
		# Oyuncunun baktığı yöne en yakın etkin düşman; arkadaki adaylar yedek.
		var en := INF
		var bakis := -oyuncu.global_transform.basis.z
		for s in Savasci.hepsi:
			if s.takim == oyuncu.savasci.takim or not s.savasiyor():
				continue
			var ara := s.govde.global_position - oyuncu.global_position
			var puan := ara.length() + 40.0 * (1.0 - bakis.dot(ara.normalized()))
			if puan < en:
				en = puan
				odak = s
		if odak == null:
			return
	for b in hedef:
		match e:
			4:
				var p: Vector3 = b.canli_merkez() - b.ileri() * 8.0
				b.emir_ver(Birlik.Emir.TUT)
				b.merkez = Vector3(clampf(p.x, -42.0, 42.0), b.merkez.y, clampf(p.z, -39.0, 39.0))
			5:
				b.emir_ver(Birlik.Emir.TUT)
				b.merkez = b.canli_merkez()
			6, 7:
				b.emir_ver(Birlik.Emir.ILERLE)
				b.ilerleme_carpani = 0.6 if e == 6 else 1.5
			8:
				b.emir_ver(Birlik.Emir.SALDIR)
				b.odak = odak
			12:
				b.emir_ver(Birlik.Emir.TUT)
				var yer := oyuncu.global_position - oyuncu.global_transform.basis.z * 12.0
				b.merkez = _emir_konumu(yer + (b.canli_merkez() - hedef[0].canli_merkez()) * 0.5)
			13:
				b.emir_ver(Birlik.Emir.TUT)
				b.merkez = b.canli_merkez()
				if b.tur == "piyade":
					b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
			14:
				b.emir_ver(Birlik.Emir.ILERLE)
				if b.tur != "suvari":
					b.duzen_ver(Birlik.Duzen.DAGINIK)
			15:
				b.emir_ver(Birlik.Emir.TUT)
				b.merkez = _emir_konumu(oyuncu.global_position + oyuncu.global_transform.basis.z * 12.0 + (b.canli_merkez() - hedef[0].canli_merkez()) * 0.5)
			16:
				var d: Savasci = b._en_yakin_dusman()
				if d == null:
					continue
				var ara: Vector3 = b.canli_merkez() - d.govde.global_position
				ara.y = 0.0
				var geri: Vector3 = ara.normalized() if ara.length_squared() > 0.01 else -b.ileri()
				b.emir_ver(Birlik.Emir.TUT)
				b.merkez = _emir_konumu(d.govde.global_position + geri * 28.0)
				b.yon = atan2(geri.x, geri.z)
			17:
				# Mevcut kuşatma yol bulma ve koç ekibi mantığı saldırıyı yönetir.
				b.emir_ver(Birlik.Emir.SALDIR)
				if b.tur == "okcu":
					b.duzen_ver(Birlik.Duzen.DAGINIK)
				elif b.tur == "piyade":
					b.duzen_ver(Birlik.Duzen.KAMA)
			18:
				b.emir_ver(Birlik.Emir.TAKIP)
				if b.tur == "piyade":
					b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
			19:
				var d: Savasci = b._en_yakin_dusman()
				if d == null:
					continue
				b.emir_ver(Birlik.Emir.TUT)
				b.merkez = b.canli_merkez()
				var ara: Vector3 = d.govde.global_position - b.merkez
				if Vector2(ara.x, ara.z).length_squared() > 0.01:
					b.yon = atan2(-ara.x, -ara.z)
		b.ek_emir = e
		b.emirli = true
		if Dunya.savunma:
			b.set_meta("elle", true)
	if secili_grup == 0:
		emir = hedef[0].emir
	_duyur(EMIR_ADLARI[e], 1.6)

func _emir_konumu(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -42.0, 42.0), 0.0, clampf(p.z, -39.0 if not Dunya.ic_duzen else -56.0, 39.0))

## Seçili grubun saf düzenini sırayla değiştir (süvaride düzen yok).
func duzen_degistir() -> void:
	var hedef := _secili_birlikler().filter(func(b): return b.tur != "suvari" and b._canli_sayisi() > 0)
	if hedef.is_empty():
		_duyur("Süvaride saf düzeni yok" if secili_grup == 3 else "Düzen alacak asker yok", 1.2)
		return
	var yeni := (grup_duzeni(secili_grup) + 1) % Birlik.Duzen.size()
	if yeni in [Birlik.Duzen.KALKAN_DUVARI, Birlik.Duzen.KAPLUMBAGA] and not hedef.any(func(b): return b.tur == "piyade"):
		yeni += 1
	for b in hedef:
		var d := yeni
		if b.tur == "okcu" and d in [Birlik.Duzen.KALKAN_DUVARI, Birlik.Duzen.KAPLUMBAGA]:
			d = Birlik.Duzen.SAF
		b.duzen_ver(d)
		b.emirli = true
	if yeni in [Birlik.Duzen.KALKAN_DUVARI, Birlik.Duzen.KAPLUMBAGA] and savasiyor():
		Ses.birlik("kalkan_vur")
	_duyur("Düzen: " + Birlik.duzen_adi(yeni), 1.6)

func _duyur(metin: String, sure := 2.5) -> void:
	duyuru = metin
	duyuru_suresi = sure

## Ölüm moral etkisi: yakındaki dostlar sarsılır, düşmanlar cesaretlenir.
var _olu := [0, 0]

## Düşman ön safından bir komutan; piyade yoksa ilk sağ kalan birlik üyesi.
func lider_belirle() -> void:
	var lider: Savasci
	for s in Savasci.hepsi:
		if s.takim != 1 or not s.savasiyor():
			continue
		if lider == null:
			lider = s
		if s.govde is Asker:
			lider = s
			break
	if lider != null:
		lider.birlik_lideri = true


func _birisi_oldu(olen: Savasci) -> void:
	if kurulum.has("t_takimlar"):
		if not _turnuva_ayakta().has(olen.takim):
			_elenenler.push_front(olen.takim)
		return
	if not olen.oyuncu_mu:
		_olu[mini(olen.takim, 1)] += 1
		_ceset_ekle(olen)
	var p := olen.govde.global_position
	for s in Savasci.hepsi:
		if not s.savasiyor():
			continue
		var d := s.govde.global_position.distance_to(p)
		if s.takim == olen.takim:
			if olen.oyuncu_mu:
				s.moral_degis(-20.0)
			elif olen.birlik_lideri:
				s.moral_degis(-14.0 if d < 20.0 else -7.0)
			elif d < 12.0:
				s.moral_degis(-6.0)
		elif d < 12.0:
			s.moral_degis(2.0)
	for b in muttefik_birlikleri + dusman_birlikleri:
		b.yuvalari_sik()

func _say() -> void:
	var m := 0
	var d := 0
	for s in Savasci.hepsi:
		if not s.savasiyor():
			continue
		if s.takim == 0: m += 1
		else: d += 1
	muttefik_canli = m
	dusman_canli = d

## Her saniye: kayıp oranına göre moral; kaçanları savaş alanından çıkar.
func _moral_tik() -> void:
	# Güvenlik ağı: yamaçta sıkışıp zeminin altına geçen gövdeyi yüzeye çıkar
	for x in Savasci.hepsi:
		if x.canli() and x.govde.global_position.y < -4.0:
			x.govde.global_position = Dunya.zemine(Vector3(clampf(x.govde.global_position.x, -40.0, 40.0), 0.5, clampf(x.govde.global_position.z, -38.0, 38.0)), 0.5)
			if x.govde is CharacterBody3D:
				x.govde.velocity = Vector3.ZERO
	if kurulum.get("turnuva", false):
		return  # turnuvada kimse kaçmaz
	# Dışarıda kimse kalmadıysa bir iki muhafız iç kapının ardında savaşı uzatmaz
	var son_muhafiz: bool = Dunya.ic_duzen and not Dunya.savunma and dusman_canli in [1, 2] and yedekte(1) == 0 and muttefik_canli >= 6
	if son_muhafiz and not _bozgun_duyuruldu[1]:
		_bozgun_duyuruldu[1] = true
		_duyur("Son muhafızlar silah bıraktı!")
	if son_muhafiz:
		for s in Savasci.hepsi:
			if s.takim == 1 and s.savasiyor():
				s.moral_degis(-200.0)
	elif Dunya.ic_duzen and not Dunya.ic_kapi_kirik:
		# İç kapının ardındakiler son ana kadar yerini bilir
		for b in dusman_birlikleri:
			if b.has_meta("ickale"):
				for u in b.uyeler:
					if is_instance_valid(u) and u.savasci.canli():
						u.savasci.moral = 90.0
						u.savasci.kaciyor = false
	var canli := [muttefik_canli + yedekte(0), dusman_canli + yedekte(1)]  # kamptakiler de moral verir
	for takim in 2:
		var biz: float = canli[takim]
		var onlar: float = canli[1 - takim]
		if kurulum.get("kusatma", false):
			# Kuşatmada saldıranlar kalabalık garnizona hazırlıklı gelir
			onlar *= 0.6 if takim == Dunya.saldiran() else 1.0
			if takim != Dunya.saldiran():
				# Surlar durdukça garnizon azlığını düşünmez; içeri girilince de yerini bilir
				biz = maxf(biz, onlar) if not sur_gecildi() else biz * 1.3
		var oran := biz / maxf(1.0, onlar)
		var kalan := biz / float(_baslangic[takim])
		var degisim := 0.0
		if oran < 0.5: degisim -= 4.0
		elif oran < 0.75: degisim -= 1.5
		elif oran > 1.5: degisim += 1.0
		if kalan < 0.35: degisim -= 3.0
		if degisim != 0.0:
			for s in Savasci.hepsi:
				if s.takim == takim and s.savasiyor():
					s.moral_degis(degisim)
	for s in Savasci.hepsi.duplicate():
		# Şehirde kaçan garnizon evlere dağılır
		var evlere: bool = Dunya.ic_duzen and s.takim != Dunya.saldiran() and s.govde.global_position.y < 3.0 and (s.govde.global_position.z < -36.0 or (Dunya.taraf(s.govde.global_position) == 2 and s.govde.global_position.z > Dunya.SUR_Z - 2.5))
		if s.kaciyor and s.canli() and (evlere or s.govde.global_position.length() > KACIS_SINIRI):
			if s.takim == 0: muttefik_kacan += 1
			else: dusman_kacan += 1
			var kb = s.govde.get("birlik")
			if is_instance_valid(kb) and kb.uyeler.has(s.govde):
				kb.uyeler.erase(s.govde)
				kb.giden_kacan += 1
				kb.uyeler_degisti()
			s.govde.queue_free()
	# Bozgun duyurusu
	var kacan_sayisi := [0, 0]
	for s in Savasci.hepsi:
		if s.kaciyor and s.canli():
			kacan_sayisi[s.takim] += 1
	if not _bozgun_duyuruldu[1] and kacan_sayisi[1] + dusman_kacan >= 3:
		_bozgun_duyuruldu[1] = true
		_duyur("Düşman kaçmaya başladı!")
	if not _bozgun_duyuruldu[0] and kacan_sayisi[0] + muttefik_kacan >= 3:
		_bozgun_duyuruldu[0] = true
		_duyur("Askerlerimiz kaçıyor!")

var _gecildi := false
var _gecildi_kare := -100

## HUD için: saniyede birkaç kez hesaplanır, bir kez geçildiyse öyle kalır.
func sur_gecildi_onbellek() -> bool:
	if not _gecildi and Engine.get_process_frames() - _gecildi_kare > 15:
		_gecildi_kare = Engine.get_process_frames()
		_gecildi = sur_gecildi()
	return _gecildi

## Saldıranlar içeri girebiliyor mu: kapı, gedik ya da surun üstüne çıkmış biri
func sur_gecildi() -> bool:
	if Dunya.kapi_kirik or Dunya.gedik:
		return true
	for s in Savasci.hepsi:
		if s.takim == Dunya.saldiran() and s.savasiyor() and Dunya.taraf(s.govde.global_position) != 0:
			return true
	return false

func _process(delta: float) -> void:
	if oyuncu == null or mevzi != null:
		return
	for k in olumler:
		k[4] -= delta
	while not olumler.is_empty() and olumler.back()[4] <= 0.0:
		olumler.pop_back()
	evre_suresi += delta
	if duyuru_suresi > 0.0:
		duyuru_suresi -= delta
	var g := Dokunmatik.ornek
	if g != null and g.taktik >= 0:
		if evre != Evre.BITTI and not kurulum.get("turnuva", false):
			taktik_ver(g.taktik)
		g.taktik = -1
	if g != null and kurulum.get("turnuva", false):
		g.emir_secimi = -1
		g.grup_secimi = -1
		g.duzen_istendi = false
		g.nara_istendi = false
		g.komut_acik = false
	# Hızlı dokunuşlar aynı kareye gelirse önce hedef grubu seç.
	if g != null and g.grup_secimi >= 0:
		grup_sec(g.grup_secimi)
		g.grup_secimi = -1
	if g != null and g.emir_secimi >= 0:
		if evre != Evre.BITTI:
			emir_ver(g.emir_secimi)
		g.emir_secimi = -1
	nara_bekleme = maxf(0.0, nara_bekleme - delta)
	if g != null and g.nara_istendi:
		g.nara_istendi = false
		if evre == Evre.SAVAS:
			nara_at()
	if g != null and g.duzen_istendi:
		g.duzen_istendi = false
		if evre != Evre.BITTI:
			duzen_degistir()
	match evre:
		Evre.GERI_SAYIM:
			if evre_suresi >= 3.0:
				evre = Evre.SAVAS
				evre_suresi = 0.0
				if g != null and not g.dokunmatik_mi() and not Ayarlar.kisayol_goruldu and not kurulum.get("egitim", false):
					Ayarlar.kisayol_goruldu = true
					Ayarlar.kaydet()
					_duyur("Yeni tuşlar: F1-F4 emir, 1-2 silah, 3 at. H: bütün kısayollar", 6.0)
				elif not kurulum.get("egitim", false):
					_duyur(plan_adi(), 2.5)
				Ses.savas_ugultusu(true)
				Ses.ortam_muzik("arena" if kurulum.get("turnuva", false) else "", "senlik" if kurulum.get("turnuva", false) else ("savas" if not kurulum.get("egitim", false) else "sakin"))
		Evre.SAVAS:
			if kurulum.get("egitim", false) and ders < 2:
				var fark := oyuncu.global_position - ders_baslangic
				if ders == 0 and Vector2(fark.x, fark.z).length() >= 2.0:
					ders_aci = 0.0
					ders_son_aci = oyuncu.global_rotation.y
					_ders_ilerle()
				elif ders == 1:
					ders_aci += absf(angle_difference(ders_son_aci, oyuncu.global_rotation.y))
					ders_son_aci = oyuncu.global_rotation.y
					if ders_aci >= Talim.BAKIS_ACISI:
						_ders_ilerle()
			_say()
			_takviye_tik(delta)
			if kurulum.get("kusatma", false) and Dunya.araclar.is_empty() and is_instance_valid(Dunya.batarya) and Dunya.batarya.ilerle(delta):
				Dunya.gedik = true
				_duyur("Sağ surda gedik açıldı! Avluya ilerle.", 3.0)
			if Dunya.ic_duzen and not Dunya.ic_kapi_kirik:
				var vuran := 0
				for s in Savasci.hepsi:
					if s.takim == Dunya.saldiran() and s.savasiyor() and Dunya.taraf(s.govde.global_position) == 2 and absf(s.govde.global_position.x) < 4.0 and s.govde.global_position.z < Dunya.IC_Z + 4.5:
						vuran += 1
				if Dunya.ic_kapi_vur(vuran, delta):
					Ses.cal("temas_tahta", Vector3(0, 2, Dunya.IC_Z), 4.0, 0.6)
					_duyur("İç kapı kırıldı! Son savunmacılar avluda.", 2.5)
			if Dunya.savunma:
				_kizgin_yag(delta)
			if Dunya.koc != null and not Dunya.kapi_kirik:
				var itici := 0
				for s in Savasci.hepsi:
					if s.takim == Dunya.saldiran() and s.canli() and not s.kaciyor and s.govde.global_position.distance_to(Dunya.koc.position) < 3.5:
						itici += 1
				if Dunya.koc_guncelle(delta, itici):
					_duyur("Kapı kırıldı!", 2.5)
			_komuta_sayac -= delta
			if _komuta_sayac <= 0.0:
				_komuta_sayac = 0.5
				if not KusatmaAraci.hepsi.is_empty():
					KusatmaAraci.ekip_dagit()
				_dusman_komutani()
				_emirsiz_karsilik()
			_moral_sayac -= delta
			if _moral_sayac <= 0.0:
				_moral_sayac = 1.0
				_moral_tik()
			if kurulum.get("turnuva", false):
				seyirci = maxf(0.0, seyirci - delta * 1.2)
			if kurulum.get("t_cesit", "") == "okculuk":
				_okculuk_tik(delta)
			elif kurulum.has("t_takimlar"):
				# Turnuva: son iki (finalde son bir) takım kalınca tur biter
				var ayakta := _turnuva_ayakta()
				if ayakta.size() <= int(kurulum.get("t_gecen", 2)):
					turnuva_gecen = turnuva_sirasi(ayakta)
					_bitir(turnuva_gecen.has(0))
				elif not oyuncu.savasci.canli():
					if not ayakta.has(0):
						turnuva_gecen = ayakta
						_bitir(false)
					else:
						_turnuva_izle(delta)
			elif dusman_canli == 0 and yedekte(1) == 0:
				_bitir(true)
			elif muttefik_canli == 0 and yedekte(0) == 0:
				_bitir(false)
			elif not oyuncu.savasci.canli():
				# Oyuncu öldü: geçecek piyade kalmadıysa yenilgi, yoksa "askerine geç" düğmesi.
				if _oyuncu_olum < 0.0:
					_oyuncu_olum = 0.0
				_oyuncu_olum += delta
				devir_adayi = oyuncu.devralinacak() if _oyuncu_olum > 1.5 else null
				if g != null and g.devral_istendi:
					g.devral_istendi = false
					if devir_adayi != null:
						oyuncu.devral(devir_adayi)
						_olu[0] += 1  # yerine geçilen asker orduya dönmez
						devir_adayi = null
						_oyuncu_olum = -1.0
				if _oyuncu_olum > 3.0 and yedekte(0, "piyade") == 0 and oyuncu.devralinacak() == null:
					_bitir(false)
			else:
				_oyuncu_olum = -1.0

## Biten turnuva turu, düğme beklenmeden bir kez işlenir ve kaydedilir.
var turnuva_metni := ""    # boş: sonraki tur var
var turnuva_kazanci := 0   # bu turda kasaya giren altın
var ok_sonucu: Array = []  # okçuluk sıralaması [[ad, puan]]

func _turnuva_isle() -> void:
	var K := Kampanya
	if not kurulum.get("turnuva", false) or K.turnuva.is_empty():
		return
	if kurulum.get("t_cesit", "") == "okculuk":
		ok_sonucu = K.Turnuva.ok_siralamasi(K.turnuva, ok_puani)
	K.savas_kazanimi(oyuncu.kazanim)
	var once: int = K.altin
	turnuva_metni = K.turnuva_sonucu(kazandi, turnuva_gecen, int(seyirci), ok_puani)
	turnuva_kazanci = K.altin - once
	K.bekleyen_savas = {"turnuva": true, "kurulum": K.turnuva_kurulumu()} if turnuva_metni == "" else {}
	if turnuva_metni != "":
		K.set_meta("sonuc", turnuva_metni)
	K.kaydet()

func ok_sirasi() -> int:
	return ok_sonucu.find_custom(func(x): return x[0] == "Sen")

## Kampanya savaşının sonucu biter bitmez işlenir ve kaydedilir: sonuç ekranında sayfa kapansa da kaybolmaz.
func _kampanya_isle() -> void:
	if kurulum.is_empty() or kurulum.get("ozel", false) or kurulum.get("turnuva", false) or Kampanya.bekleyen_savas.is_empty() or Kampanya.ordular.is_empty():
		return
	Kampanya.savas_kazanimi(oyuncu.kazanim)
	var sv: Savasci = oyuncu.savasci
	Kampanya.can_yuzde = clampf(sv.can / sv.azami_can * 100.0, 15.0, 100.0) if sv.canli() else 15.0
	var o := kayip_oranlari()
	Kampanya.savas_sonucu(kazandi, o[0], o[1])

func _bitir(k: bool) -> void:
	if is_instance_valid(Dokunmatik.ornek):
		Dokunmatik.ornek.harita_kapat()
	kazandi = k
	for s in Savasci.hepsi:
		if s.kaciyor and s.canli():
			if s.takim == 0: muttefik_kacan += 1
			else: dusman_kacan += 1
	evre = Evre.BITTI
	evre_suresi = 0.0
	Ses.savas_ugultusu(false)
	_turnuva_isle()
	_kampanya_isle()
	if k and kurulum.get("turnuva", false):
		Ses.cal("alkis", oyuncu.global_position)
	Ses.bitis("zafer" if k or ok_sirasi() in [0, 1, 2] else "yenilgi")

## Kampanya için kayıp oranları [müttefik, düşman]: ölenler / sahaya çıkanlar.
func kayip_oranlari() -> Array:
	var olu: Array = _olu
	return [float(olu[0]) / maxf(1.0, uretilen[0]), float(olu[1]) / maxf(1.0, uretilen[1])]

func olum_kaydi(olduren: Savasci, olen: Savasci) -> void:
	var o_ad := olduren.tur_adi if olduren != null else "?"
	var o_tk := olduren.takim if olduren != null else -1
	olumler.push_front([o_ad, o_tk, olen.tur_adi, olen.takim, 6.0])
	if olumler.size() > 5:
		olumler.pop_back()

## Birleşik emirler grup seçimini değiştirmez. Yeni bir doğrudan emir manevrayı keser.
func taktik_ver(t: int) -> void:
	if kurulum.get("turnuva", false) or bitti():
		return
	if kurulum.get("kusatma", false):
		_duyur("Bu manevra yalnız açık arazide kullanılabilir.")
		return
	var okcular: Birlik
	var piyade: Birlik
	var atlilar: Array[Birlik] = []
	for b in muttefik_birlikleri:
		if b._canli_sayisi() == 0:
			continue
		match b.tur:
			"okcu": okcular = b
			"piyade": piyade = b
			"suvari": atlilar.append(b)
	if t == 2:
		if okcular == null or piyade == null:
			_duyur("Koruma için piyade ve yaya okçu gerekiyor.")
			return
		piyade.okcu_koru(okcular)
		piyade.emirli = true
		okcular.emirli = true
		_duyur("Piyade okçuların önünde kalkan duvarı kuruyor.")
		return
	if atlilar.is_empty():
		_duyur("Kanat hücumu için süvari gerekiyor.")
		return
	var dusman := Vector3.ZERO
	var n := 0
	for s in Savasci.hepsi:
		if s.takim != 0 and s.savasiyor():
			dusman += s.govde.global_position
			n += 1
	if n == 0:
		return
	dusman /= n
	var ileri := dusman - oyuncu.global_position
	ileri.y = 0
	ileri = ileri.normalized() if ileri.length_squared() > 0.1 else Vector3.FORWARD
	var yan := ileri.cross(Vector3.UP) * (-1.0 if t == 0 else 1.0)
	for i in atlilar.size():
		atlilar[i].set_meta("yon_emri", t)
		atlilar[i].emirli = true
		atlilar[i].kanada_git(dusman + yan * (17.0 + i * 6.0) + ileri * 3.0)
	_duyur("Süvari sol kanattan dolaşıyor!" if t == 0 else "Süvari sağ kanattan dolaşıyor!")
