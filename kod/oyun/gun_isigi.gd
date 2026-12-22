extends RefCounted
## Her örnek tek bir sahnenin ilk değerlerinden hesaplar. Ayar değişikliği
## ve kayıt yükleme sonrasında ışık katsayıları üst üste çarpılmaz.
var ortam: Environment
var gunes: DirectionalLight3D
var ilk_enerji: float
var ilk_ortam: float
var ilk_renk: Color
var ilk_sis: float
var ilk_sis_renk: Color
var ilk_aci: Vector3
var ilk_poz: float
var ilk_kontrast: float
## Yürünen sahnelerde gece ay ışığı: göz karanlığa alışır, siyahlar ezilmez (harita 1 kalır)
var gece_poz := 1.0

func _init(e: Environment, g: DirectionalLight3D) -> void:
	ortam = e
	gunes = g
	ilk_enerji = g.light_energy
	ilk_renk = g.light_color
	ilk_aci = g.rotation_degrees
	ilk_ortam = e.ambient_light_energy
	ilk_sis = e.fog_density
	ilk_sis_renk = e.fog_light_color
	ilk_poz = e.tonemap_exposure
	ilk_kontrast = e.adjustment_contrast

## 120 günlük yıl, 30 günlük mevsimler. Yaz ortasında 15, kış
## ortasında 9 saat gündüz; geçişler süreklidir.
static func gunduz_suresi(saat: float) -> float:
	if not is_finite(saat) or saat < 0.0:
		saat = 0.0
	var gun := fposmod(saat / 24.0, 120.0)
	return 12.0 + 3.0 * cos((gun - 45.0) * TAU / 120.0)

## Güneşin ufka göre normalize yüksekliği; öğle +1, gece -1,
## doğuş/batış 0. Mevsim geçişi ışıkta ani sıçrama oluşturmaz.
static func gunes_yuksekligi(saat: float) -> float:
	if not is_finite(saat) or saat < 0.0:
		saat = 0.0
	var zaman := fposmod(saat, 24.0)
	var aci := cos((zaman - 12.0) * PI / 12.0)
	var ufuk := cos(PI * gunduz_suresi(saat) / 24.0)
	var fark := aci - ufuk
	return fark / (1.0 - ufuk if fark >= 0.0 else 1.0 + ufuk)

func uygula(saat: float, hava: Dictionary, golge: bool) -> void:
	if not is_finite(saat) or saat < 0.0:
		saat = 0.0
	var zaman := fposmod(saat, 24.0)
	var yukseklik := gunes_yuksekligi(saat)
	var gun := smoothstep(-0.23, 0.35, yukseklik)
	var kizil := 1.0 - smoothstep(0.0, 0.45, absf(yukseklik))
	var kapali := clampf(hava.yogunluk, 0.0, 1.0)
	var sis := clampf((1.0 - float(hava.get("gorus", 1.0))) * 1.5, 0.0, 1.0) if hava.has("gorus") else (kapali if hava.tur == "sis" else kapali * 0.28)
	var gece := Color("9abafa")
	gunes.light_color = gece.lerp(ilk_renk, gun).lerp(Color("ffab6d"), kizil * 0.8)
	gunes.light_energy = ilk_enerji * lerpf(0.24, 1.0, gun) * (1.0 - kapali * 0.55)
	gunes.rotation_degrees = Vector3(lerpf(-12.0, ilk_aci.x, absf(yukseklik)),
		ilk_aci.y + sin((zaman - 12.0) * PI / 12.0) * 62.0, 0.0)
	gunes.shadow_enabled = golge and gun > 0.28 and sis < 0.85
	ortam.ambient_light_energy = ilk_ortam * lerpf(0.52, 1.0, gun)
	ortam.background_energy_multiplier = lerpf(0.17, 1.0, gun) * (1.0 - kapali * 0.32)
	if gece_poz != 1.0:
		ortam.tonemap_exposure = ilk_poz * lerpf(gece_poz, 1.0, gun)
		ortam.adjustment_contrast = lerpf(1.0, ilk_kontrast, gun)
	ortam.fog_light_color = Color("354865").lerp(ilk_sis_renk, gun).lerp(Color("dc956b"), kizil * 0.38)
	if hava.tur == "toz":
		ortam.fog_light_color = ortam.fog_light_color.lerp(Color("c9a478"), kapali * 0.7)
	elif hava.tur in ["kar", "tipi"]:
		ortam.fog_light_color = ortam.fog_light_color.lerp(Color("b3c4d9"), kapali * 0.6)
	ortam.fog_density = ilk_sis * (1.0 + 3.0 * sis)
	ortam.fog_sky_affect = 0.08 + 0.64 * kapali
