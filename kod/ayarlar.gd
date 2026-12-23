extends Node
## Oyuncu ayarları: user://ayarlar.cfg dosyasında saklanır.

signal degisti

const DOSYA := "user://ayarlar.cfg"
const SURUM := 2
const KALITELER := ["Düşük", "Orta", "Yüksek"]

var hassasiyet := 1.0        # bakış hassasiyeti çarpanı (0.3 - 2.5)
var dikey_ters := false
var kalite := 1              # 0 düşük, 1 orta, 2 yüksek
var cozunurluk := 1.0        # 3B görüntü ölçeği (0.5 - 1.0)
var cimen := 1.0             # çimen yoğunluğu (0 - 1.5)
var golgeler := true
var muzik := 0.7             # müzik düzeyi (0 - 1), ana sesin altında
var ses := 0.8               # ana ses (0 - 1)
var fps_goster := true
var kare_siniri := 0
# Kayıtlarda 2 hâlâ 60 FPS. Menüde sıralamayı kimliklerden ayrı tut.
const KARE_HIZLARI := [0, 30, 60, 45]
const PROFIL_ADLARI := ["Pil tasarrufu", "Dengeli", "Akıcı", "Ultra"]
const PROFIL_ALANLARI := ["kalite", "cozunurluk", "cimen", "golgeler", "kare_siniri", "otomatik_olcek"]
const PROFILLER := [
	[0, 0.60, 0.0, false, 1, true],
	[1, 0.75, 0.5, false, 3, true],
	[1, 0.85, 0.7, true, 2, true],
	[2, 1.00, 1.0, true, 2, false],
]
var otomatik_olcek := false
var _olcek := 1.0
var _sure := 0.0
var _kare := 0
var _iyi_sure := 0.0
var _bekle := 2.0
var asker_sayisi := 1.0      # sahadaki asker bütçesi, 45'in katı (SAVAS_BOYLARI)
## Aynı anda sahada olan toplam asker. Kalanlar takviye olarak gelir. Büyük boylar güçlü cihaz ister.
const SAVAS_BOYLARI := [[0.7, "Hafif · 30"], [1.0, "Küçük · 45"], [1.33, "Olağan · 60"], [2.2, "Orta · 100"], [4.0, "Büyük · 180"], [5.55, "Dev · 250 (deneysel)"]]
var titresim := true
var kan_efekti := true
var kivilcim := true
var hasar_yonu := true
var dost_atesi := false
const Menzil := preload("res://kod/dovus/menzil_dengesi.gd")
var menzilli_silah := "kisa_yay"
const Binek := preload("res://kod/dovus/binek_dengesi.gd")
var binek_turu := "hafif_savas_ati"
const Zorluk := preload("res://kod/dovus/zorluk_dengesi.gd")
var zorluk := "normal"
var kamera_sarsinti := 1.0
var taktik_yavas := false
## Ekran düzeni (0.93): joystick ve düğmelerin tarafı, düğme boyu, sürüklenen yerler, mini harita, ek kenar payı.
var solak := false
var dugme_boyu := 1.0
var dugme_yerleri := {}
var mini_harita := 1  # 0 kapalı, 1 normal, 2 büyük
var kenar_payi := 0.0
## Erişilebilirlik (0.94)
var yazi_boyu := 1.0
var renk_paleti := 0  # Tema.PALETLER
var takim_isareti := false
var blok_kilit := false  # BLOK basılı tutmak yerine dokununca açılıp kapanır
var parlama := true  # hasar alınca kenarların kızarması ve nabız
var rehber_adim := 0
var kisayol_goruldu := false  # 1.4.3 tuş düzeni bir kez bildirildi
var dil := "tr"  # "tr" ya da "en"
var _taktik_etkin := false
var _vurus_etkin := false
var _vurus_no := 0
## Kolay kontrol: blok yönü otomatik, kaydırmadan saldırınca açık taraf seçilir, güçlü nişan yardımı.
var kolay_kontrol := true
## Oyuncunun yakın dövüş silahı (yeni savaşta geçerli).
var oyuncu_silah := 0
const SILAHLAR := ["Kılıç", "Balta", "Mızrak", "İki elli", "Topuz"]
const SILAH_SINIFLARI := ["kilic", "balta", "mizrak", "iki_elli", "topuz"]

func silah_indisi() -> int:
	return oyuncu_silah if oyuncu_silah >= 0 and oyuncu_silah < SILAH_SINIFLARI.size() else 0


const ALANLAR := ["hassasiyet", "dikey_ters", "kalite", "cozunurluk", "cimen", "golgeler", "ses", "muzik",
	"fps_goster", "kare_siniri", "otomatik_olcek", "asker_sayisi", "titresim", "kamera_sarsinti", "kolay_kontrol", "oyuncu_silah",
	"kan_efekti", "kivilcim", "hasar_yonu", "dost_atesi", "menzilli_silah", "binek_turu", "zorluk", "taktik_yavas",
	"solak", "dugme_boyu", "dugme_yerleri", "mini_harita", "kenar_payi",
	"yazi_boyu", "renk_paleti", "takim_isareti", "blok_kilit", "parlama", "rehber_adim", "kisayol_goruldu", "dil"]

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(DOSYA) == OK:
		for a in ALANLAR:
			set(a, c.get_value("ayar", a, get(a)))
		asker_sayisi = clampf(asker_sayisi, 0.35, 5.6)
		_duzen_onar()
		if not c.has_section_key("ayar", "rehber_adim"):
			rehber_adim = 99  # rehberden önce de oynayan oyuncu
		if not Menzil.PROFILLER.has(menzilli_silah):
			menzilli_silah = "kisa_yay"
		if not Binek.KIMLIKLER.has(binek_turu):
			binek_turu = "hafif_savas_ati"
		if not Zorluk.KIMLIKLER.has(zorluk):
			zorluk = "normal"
		# Eski kayıt: telefon varsayılanlarını yeni (hafif) değerlere çek
		if c.get_value("ayar", "surum", 1) < SURUM and OS.has_feature("web"):
			cozunurluk = minf(cozunurluk, 0.7)
			asker_sayisi = minf(asker_sayisi, 0.7)
			kalite = mini(kalite, 1)
			kolay_kontrol = true
			kaydet()
	else:
		# İlk açılış: web'de çözünürlüğü biraz düşür.
		if OS.has_feature("web"):
			cozunurluk = 0.7
			asker_sayisi = 0.7  # telefonda daha küçük ordular: takılma olmasın
	uygula()
	add_child(load("res://kod/tani.gd").new())
	if OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile"):
		add_child.call_deferred(load("res://kod/arayuz/dik_ekran.gd").new())

func _duzen_onar() -> void:
	dugme_boyu = clampf(dugme_boyu, 0.8, 1.2) if is_finite(dugme_boyu) else 1.0
	kenar_payi = clampf(kenar_payi, 0.0, 0.06) if is_finite(kenar_payi) else 0.0
	mini_harita = clampi(mini_harita, 0, 2)
	yazi_boyu = clampf(yazi_boyu, 1.0, 1.3) if is_finite(yazi_boyu) else 1.0
	renk_paleti = clampi(renk_paleti, 0, 2)
	rehber_adim = maxi(0, rehber_adim)
	dil = "en" if str(dil) == "en" else "tr"
	for id in dugme_yerleri.keys():
		if not (dugme_yerleri[id] is Vector2 and dugme_yerleri[id].is_finite()):
			dugme_yerleri.erase(id)

func kaydet() -> void:
	var c := ConfigFile.new()
	for a in ALANLAR:
		c.set_value("ayar", a, get(a))
	c.set_value("ayar", "surum", SURUM)
	c.save(DOSYA)

func profil_no() -> int:
	for i in PROFILLER.size():
		var uyuyor := true
		for j in PROFIL_ALANLARI.size():
			var deger = get(PROFIL_ALANLARI[j])
			var hedef = PROFILLER[i][j]
			if not (is_equal_approx(deger, hedef) if deger is float else deger == hedef):
				uyuyor = false
				break
		if uyuyor:
			return i
	return -1

func profil_uygula(i: int) -> void:
	if i < 0 or i >= PROFILLER.size():
		return
	for j in PROFIL_ALANLARI.size():
		set(PROFIL_ALANLARI[j], PROFILLER[i][j])
	_degistir()

func ata(alan: String, deger) -> void:
	set(alan, deger)
	if alan in ["kan_efekti", "kivilcim"] and not deger:
		for etki in get_tree().get_nodes_in_group("darbe_" + alan):
			etki.hide()
			etki.queue_free()
	_degistir()

func _degistir() -> void:
	uygula()
	kaydet()
	degisti.emit()

## Vitrin kalitesi de oyuncunun belirlediği sınırlar içinde kalır.
var vitrin_acik := false

func vitrin(acik: bool) -> void:
	vitrin_acik = acik
	uygula()

## Bir alt görüntü alanını (SubViewport) da vitrin kalitesine getirir.
func vitrin_alani(vp: Viewport) -> void:
	vp.msaa_3d = Viewport.MSAA_2X if kalite == 2 else Viewport.MSAA_DISABLED
	vp.scaling_3d_scale = cozunurluk
	vp.positional_shadow_atlas_size = 2048 if golgeler and kalite == 2 else 0

# İşletim sistemi bu iki bildirimi farklı sırayla gönderebilir.
var _odak_disinda := false
var _askida := false

func _notification(olay: int) -> void:
	match olay:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_odak_disinda = true
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_odak_disinda = false
		NOTIFICATION_APPLICATION_PAUSED:
			_askida = true
		NOTIFICATION_APPLICATION_RESUMED:
			_askida = false
		_:
			return
	if is_node_ready():
		_kare_ayarla()

func _kare_ayarla() -> void:
	var arka := _odak_disinda or _askida
	Engine.max_fps = 15 if arka else KARE_HIZLARI[kare_siniri]
	_sure = 0.0
	_kare = 0
	_iyi_sure = 0.0
	_bekle = 2.0
	set_process(not arka and otomatik_olcek and not vitrin_acik and cozunurluk > 0.5)

func uygula() -> void:
	Tema.yazi = clampf(yazi_boyu, 1.0, 1.3)
	Tema.palet = clampi(renk_paleti, 0, 2)
	Ceviri.dil_sec(dil)
	kalite = clampi(kalite, 0, 2)
	cozunurluk = clampf(cozunurluk, 0.5, 1.0)
	kare_siniri = clampi(kare_siniri, 0, KARE_HIZLARI.size() - 1)
	_olcek = cozunurluk
	_kare_ayarla()
	var vp := get_viewport()
	vp.scaling_3d_scale = _olcek
	var yuksek := vitrin_acik and kalite == 2
	vp.msaa_3d = Viewport.MSAA_2X if yuksek else Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(1024 if kalite == 0 else 2048, true)
	var filtre := RenderingServer.SHADOW_QUALITY_HARD
	if yuksek:
		filtre = RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
	elif kalite > 0 and not OS.has_feature("web"):
		filtre = RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW
	RenderingServer.directional_soft_shadow_filter_set_quality(filtre)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	# Uzaktaki askerler telefonda daha erken hafif örgüye geçer
	vp.mesh_lod_threshold = [6.0, 4.0, 1.5][kalite] if telefon() else 1.0
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(ses, 0.001)))
	AudioServer.set_bus_mute(bus, ses <= 0.001)

## Telefon / web (uyumluluk çizicisi): ağır efektler kısılır.
static var _telefon := -1

static func telefon() -> bool:
	if _telefon < 0:
		_telefon = 1 if (OS.has_feature("web") or OS.has_feature("mobile") or RenderingServer.get_current_rendering_method() == "gl_compatibility") else 0
	return _telefon == 1

func titret(ms: int) -> void:
	if titresim:
		Input.vibrate_handheld(ms)

## Yalnızca 3B savaş görüntüsünü değiştir. Arayüz, dokunma alanları ve kayıtlı
## üst sınır değişmez. Isınmada kademeli düşür, toparlamada acele etme.
func _process(delta: float) -> void:
	if not is_equal_approx(Engine.time_scale, 1.0) or delta <= 0.0 or delta > 0.25:
		return
	if _bekle > 0.0:
		_bekle -= delta
		return
	_kare += 1
	_sure += delta
	if _sure < 1.5:
		return
	var hedef := float(Engine.max_fps) if Engine.max_fps > 0 else 60.0
	var yeni := olcek_hesapla(_kare / _sure, hedef, _sure)
	_sure = 0.0
	_kare = 0
	if not is_equal_approx(yeni, _olcek):
		_olcek = yeni
		get_viewport().scaling_3d_scale = yeni
		_bekle = 1.0

func olcek_hesapla(fps: float, hedef: float, sure: float) -> float:
	_iyi_sure = _iyi_sure + sure if fps >= hedef * 0.97 else 0.0
	if fps < hedef * 0.83:
		return maxf(0.5, _olcek - 0.05)
	if _iyi_sure >= 6.0:
		_iyi_sure = 0.0
		return minf(cozunurluk, _olcek + 0.05)
	return _olcek

## Tek zaman ölçeği sahibi: taktik harita ile kısa darbe yavaşlatması çakışmaz.
func taktik_zaman(acik: bool) -> void:
	_taktik_etkin = acik
	_zaman_uygula()

func _zaman_uygula() -> void:
	Engine.time_scale = minf(0.3 if _vurus_etkin else 1.0, 0.35 if _taktik_etkin and taktik_yavas else 1.0)

func vurus_yavaslat() -> void:
	_vurus_no += 1
	var no := _vurus_no
	_vurus_etkin = true
	_zaman_uygula()
	await get_tree().create_timer(0.04, true, false, true).timeout
	if no == _vurus_no:
		_vurus_etkin = false
		_zaman_uygula()
