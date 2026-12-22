extends RefCounted
## Sahnelerin temel ışığı. Ortam değerleri ortam/<ad>.tres içindedir, güneş burada.
## Saat ve hava (GunIsigi) bu temel tonun üstüne çalışır; kaynak paylaşılmasın diye kopya verilir.

## [renk, enerji, yükseklik (derece)]
const GUNES := {
	"savas": [Color("ffd3a0"), 1.6, 25.0],
	"turnuva": [Color("fff0d6"), 1.7, 50.0],
	"sehir": [Color("ffca8c"), 1.55, 32.0],
	"koy": [Color("ffce94"), 1.55, 30.0],
}

const GECE_POZ := 2.8

static func web() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"

static func ortam(ad: String) -> Environment:
	var e: Environment = load("res://ortam/%s.tres" % ad).duplicate()
	if web():
		# Web'deki basit çizici (Compatibility) daha parlak ton eşler: dengele
		e.ambient_light_energy *= 0.67
		e.tonemap_exposure *= 0.86
		e.adjustment_saturation *= 0.93
		e.adjustment_contrast += 0.03
	return e

## yon: güneşin yatay açısı (derece)
static func gunes(ad: String, g: DirectionalLight3D, yon := NAN) -> void:
	var d: Array = GUNES[ad]
	g.light_color = d[0]
	g.light_energy = float(d[1]) * (0.88 if web() else 1.0)
	g.rotation_degrees = Vector3(-float(d[2]), g.rotation_degrees.y if is_nan(yon) else yon, 0)
	g.shadow_enabled = true
