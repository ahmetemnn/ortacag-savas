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
var ses := 0.8               # ana ses (0 - 1)
var fps_goster := true
var asker_sayisi := 1.0      # ordu büyüklüğü çarpanı (0.5 - 1.5)
var titresim := true
var kamera_sarsinti := 1.0
## Kolay kontrol: blok yönü otomatik, kaydırmadan saldırınca açık taraf seçilir, güçlü nişan yardımı.
var kolay_kontrol := true
## Oyuncunun yakın dövüş silahı (yeni savaşta geçerli).
var oyuncu_silah := 0
const SILAHLAR := ["Kılıç", "Balta", "Mızrak", "İki elli"]
const SILAH_SINIFLARI := ["kilic", "balta", "mizrak", "iki_elli"]

const ALANLAR := ["hassasiyet", "dikey_ters", "kalite", "cozunurluk", "cimen", "golgeler", "ses",
	"fps_goster", "asker_sayisi", "titresim", "kamera_sarsinti", "kolay_kontrol", "oyuncu_silah"]

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(DOSYA) == OK:
		for a in ALANLAR:
			set(a, c.get_value("ayar", a, get(a)))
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

func kaydet() -> void:
	var c := ConfigFile.new()
	for a in ALANLAR:
		c.set_value("ayar", a, get(a))
	c.set_value("ayar", "surum", SURUM)
	c.save(DOSYA)

func ata(alan: String, deger) -> void:
	set(alan, deger)
	uygula()
	kaydet()
	degisti.emit()

## Ana menü, karakter oluşturma ve kampanya haritası: savaş kadar yük yok, en yüksek görüntü kalitesi.
var vitrin_acik := false

func vitrin(acik: bool) -> void:
	vitrin_acik = acik
	uygula()

## Bir alt görüntü alanını (SubViewport) da vitrin kalitesine getirir.
func vitrin_alani(vp: Viewport) -> void:
	vp.msaa_3d = Viewport.MSAA_4X
	vp.scaling_3d_scale = 1.0
	vp.positional_shadow_atlas_size = 2048

func uygula() -> void:
	var vp := get_viewport()
	if vitrin_acik:
		vp.scaling_3d_scale = 1.0
		vp.msaa_3d = Viewport.MSAA_4X
		RenderingServer.directional_shadow_atlas_set_size(4096, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	else:
		vp.scaling_3d_scale = cozunurluk
		vp.msaa_3d = Viewport.MSAA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD if OS.has_feature("web") else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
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
