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

func _init(e: Environment, g: DirectionalLight3D) -> void:
	ortam = e
	gunes = g
	ilk_enerji = g.light_energy
	ilk_renk = g.light_color
	ilk_aci = g.rotation_degrees
	ilk_ortam = e.ambient_light_energy
	ilk_sis = e.fog_density
	ilk_sis_renk = e.fog_light_color

func uygula(saat: float, hava: Dictionary, golge: bool) -> void:
	var zaman := fposmod(saat, 24.0)
	var yukseklik := cos((zaman - 12.0) * PI / 12.0)
	var gun := smoothstep(-0.23, 0.35, yukseklik)
	var kizil := 1.0 - smoothstep(0.0, 0.45, absf(yukseklik))
	var kapali := clampf(hava.yogunluk, 0.0, 1.0)
	var sis := kapali if hava.tur == "sis" else kapali * 0.28
	var gece := Color("9abafa")
	gunes.light_color = gece.lerp(ilk_renk, gun).lerp(Color("ffab6d"), kizil * 0.8)
	gunes.light_energy = ilk_enerji * lerpf(0.24, 1.0, gun) * (1.0 - kapali * 0.55)
	gunes.rotation_degrees = Vector3(lerpf(-12.0, ilk_aci.x, absf(yukseklik)),
		ilk_aci.y + sin((zaman - 12.0) * PI / 12.0) * 62.0, 0.0)
	gunes.shadow_enabled = golge and gun > 0.28 and sis < 0.85
	ortam.ambient_light_energy = ilk_ortam * lerpf(0.52, 1.0, gun)
	ortam.background_energy_multiplier = lerpf(0.17, 1.0, gun) * (1.0 - kapali * 0.32)
	ortam.fog_light_color = Color("354865").lerp(ilk_sis_renk, gun).lerp(Color("dc956b"), kizil * 0.38)
	ortam.fog_density = ilk_sis * (1.0 + 3.0 * sis)
	ortam.fog_sky_affect = 0.08 + 0.64 * kapali
