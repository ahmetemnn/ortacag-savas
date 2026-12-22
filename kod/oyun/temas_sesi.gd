extends RefCounted
## Özgün kısa PCM sentezi; yalnız başlangıçta, yerel RNG. Mevcut hasar mantığından bağımsız.
const MALZEMELER := ["tahta", "deri", "zincir", "levha", "tas"]
const ESYA := {
	"kece_baslik": "deri", "kapitone": "deri", "deri_zirh": "deri",
	"deri_eldiven": "deri", "deri_cizme": "deri",
	"zincir_gomlek": "zincir", "zincir_eldiven": "zincir", "zincir_dizlik": "zincir",
	"demir_baslik": "levha", "burunluk_migfer": "levha", "kapali_migfer": "levha",
	"pul_zirh": "levha", "levha_zirh": "levha", "levha_eldiven": "levha", "levha_bacaklik": "levha",
	"tahta_kalkan": "tahta", "demir_kalkan": "tahta", "kusatma_kalkani": "tahta",
}
static func esya(id: String) -> String:
	if Kampanya.Demirci.ozel_mi(id):
		return {"govde": "zincir", "bas": "levha", "kalkan": "tahta"}.get(Kampanya.Demirci.kayit(id)["tur"], "")
	var k := Esyalar.kok(id)
	if ESYA.has(k) or not Esyalar.var_mi(id):
		return ESYA.get(k, "")
	match Esyalar.tur(id):
		"kalkan": return "tahta"
		"eldiven", "bacak": return ["deri", "zincir", "levha"][clampi(Esyalar.kademe(id) - 1, 0, 2)]
		"bas", "govde": return {"e_deri": "deri", "e_basl": "deri", "e_zincir": "zincir"}.get(Esyalar.simge(id), "levha")
	return ""
static func efekt(malzeme: String, varsayilan: String) -> String:
	return "temas_" + malzeme if malzeme in MALZEMELER else varsayilan
static func uret(malzeme: String, varyant: int) -> AudioStreamWAV:
	var i := MALZEMELER.find(malzeme)
	if i < 0:
		return null
	const HIZ := 16000
	var boy := int(HIZ * [0.18, 0.14, 0.26, 0.31, 0.22][i])
	var veri := PackedByteArray()
	veri.resize(boy * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4900 + i * 11 + varyant
	var onceki := 0.0
	for n in boy:
		var t := float(n) / HIZ
		var gurultu := rng.randf_range(-1.0, 1.0)
		onceki = lerpf(onceki, gurultu, [0.27, 0.12, 0.64, 0.52, 0.75][i])
		var f: float = [135.0, 84.0, 780.0, 510.0, 220.0][i] * (1.0 + 0.05 * varyant)
		var ton := sin(TAU * t * f) + 0.38 * sin(TAU * t * f * 2.71)
		var kuyruk := exp(-t * [32.0, 45.0, 21.0, 13.0, 24.0][i])
		var zarf := minf(1.0, t * 1000.0) * minf(1.0, float(boy - 1 - n) / 100.0)
		var deger := (ton * 0.30 * kuyruk + onceki * 0.55 * exp(-t * 52.0)) * zarf
		veri.encode_s16(n * 2, int(clampf(deger, -0.95, 0.95) * 32767))
	var ses := AudioStreamWAV.new()
	ses.format = AudioStreamWAV.FORMAT_16_BITS
	ses.mix_rate = HIZ
	ses.data = veri
	return ses
