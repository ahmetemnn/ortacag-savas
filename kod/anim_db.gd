extends Node
## Mixamo animasyonlarını yükler, önbelleğe alır ve tek bir AnimationLibrary olarak sunar.
## Bütün Mixamo karakterleri aynı iskeleti kullandığı için aynı kütüphane hepsine takılabilir.

const SS := "res://assets/animasyon/kilic_kalkan/sword and shield %s.fbx"
const LB := "res://assets/animasyon/okcu/standing %s.fbx"
const GS := "res://assets/animasyon/iki_elli/great sword %s.fbx"
const IE := "res://assets/animasyon/iki_elli/two handed sword %s.fbx"
const OK := "res://assets/animasyon/okcu/%s.fbx"

## anahtar -> [dosya, döngü mü, yerinde mi (kök hareketi silinsin mi)]
const LISTE := {
	"bekle": [SS % "idle", true, true],
	"yuru": [SS % "walk", true, true],
	"kos": [SS % "run", true, true],
	# Not: "strafe" sağa, "strafe (2)" sola yürür (kalça hareketi ölçülerek bulundu).
	"yan_sol": [SS % "strafe (2)", true, true],
	"yan_sag": [SS % "strafe", true, true],
	"geri": [SS % "walk (2)", true, true],
	"atak_tepe": [SS % "attack (4)", false, true],
	"atak_sol": [SS % "slash", false, true],
	"atak_sag": [SS % "slash", false, true],
	"atak_durt": [SS % "attack (4)", false, true],
	"blok": [SS % "block idle", true, true],
	"blok_darbe": [SS % "block", false, true],
	"darbe": [SS % "impact", false, true],
	"darbe2": [SS % "impact (2)", false, true],
	"olum": [SS % "death", false, false],
	"olum2": [SS % "death (2)", false, false],
	"bekle2": [SS % "idle (4)", true, true],
	"darbe3": [SS % "impact (3)", false, true],
	"tekme": [SS % "kick", false, true],
	"zafer": [SS % "idle (2)", false, true],
	"kilic_cek": ["res://assets/animasyon/kilic_kalkan/draw sword 1.fbx", false, true],
	# iki elli kılıç
	"ik_bekle": [GS % "idle", true, true],
	"ik_yuru": [GS % "walk", true, true],
	"ik_kos": [GS % "run (2)", true, true],
	"ik_yan_sol": [GS % "strafe", true, true],
	"ik_yan_sag": [GS % "strafe (2)", true, true],
	"ik_geri": [GS % "walk (2)", true, true],
	"ik_blok": [GS % "blocking", false, true],
	"ik_darbe": [GS % "impact", false, true],
	"ik_darbe2": [GS % "impact (2)", false, true],
	"ik_olum": [IE % "death", false, false],
	"ik_olum2": [IE % "death (2)", false, false],
	"ik_atak_tepe": [GS % "slash", false, true],
	"ik_atak_sol": [GS % "slash (3)", false, true],
	"ik_atak_sag": [GS % "slash", false, true],
	"ik_atak_durt": [GS % "attack", false, true],
	"ik_zafer": [GS % "idle (2)", false, true],
	"ik_kilic_cek": ["res://assets/animasyon/iki_elli/draw a great sword 1.fbx", false, true],
	# okçu
	"ok_bekle": [LB % "idle 01", true, true],
	"ok_kus": [LB % "equip bow", false, true],
	"serbest": [OK % "unarmed idle 01", true, true],
	"incele": [LB % "idle 03 examine", true, true],
	"bakin": [LB % "idle 02 looking", true, true],
	"ok_kos": [LB % "run forward", true, true],
	"ok_yuru": [LB % "walk forward", true, true],
	"ok_yan_sol": [LB % "walk left", true, true],
	"ok_yan_sag": [LB % "walk right", true, true],
	"ok_yuru_geri": [LB % "walk back", true, true],
	"ok_zafer": [LB % "idle 02 looking", false, true],
	"dusus": [OK % "fall a loop", true, true],
	"inis": [OK % "fall a land to standing idle 01", false, true],
	"inis_kos": [OK % "fall a land to run forward", false, true],
	"ok_cek": [LB % "draw arrow", false, true],
	"ok_nisan": [LB % "aim overdraw", false, true],
	"ok_geri": [LB % "run back", true, true],
	"ok_darbe": [LB % "react small from front", false, true],
	"ok_olum2": [LB % "death forward 01", false, false],
	"ok_at": [LB % "aim recoil", false, true],
	"ok_olum": [LB % "death backward 01", false, false],
	"ok_darbe_kafa": [LB % "react small from headshot", false, true],
}

## Saldırı animasyonlarında kılıcın kalkış ve vuruş anları (saniye).
## Değerler el kemiğinin hareketi ölçülerek bulundu.
## bas: animasyonun oynatılmaya başlanacağı an (uzun girişleri atlamak için)
## tepe: kılıcın en geride olduğu an (basılı tutulurken burada beklenir)
## vurus: darbenin hedefe ulaştığı an
## son: toparlanmanın bittiği an
const ATAK := {
	"atak_tepe": {"bas": 0.0, "tepe": 0.3, "vurus": 0.42, "son": 0.85},
	"atak_sol": {"bas": 0.05, "tepe": 0.4, "vurus": 0.68, "son": 1.05},
	"atak_sag": {"bas": 0.05, "tepe": 0.4, "vurus": 0.68, "son": 1.05},
	"atak_durt": {"bas": 0.0, "tepe": 0.3, "vurus": 0.42, "son": 0.85},
	"tekme": {"bas": 0.0, "tepe": 0.25, "vurus": 0.75, "son": 1.15},
	"ik_atak_tepe": {"bas": 0.1, "tepe": 0.42, "vurus": 0.66, "son": 1.05},
	"ik_atak_sol": {"bas": 0.05, "tepe": 0.45, "vurus": 0.9, "son": 1.4},
	"ik_atak_sag": {"bas": 0.1, "tepe": 0.42, "vurus": 0.66, "son": 1.05},
	"ik_atak_durt": {"bas": 0.0, "tepe": 0.3, "vurus": 0.47, "son": 0.9},
}

## Aynı yöne ait farklı saldırı animasyonları: askerler hep aynı hareketi yapmasın.
const VARYANT := {
}

## kume: "" (kılıç-kalkan) ya da "ik_" (iki elli). Yöne uygun bir saldırı anahtarı seçer.
func atak_sec(kume: String, yon: int) -> String:
	var a := kume + atak_anahtari(yon)
	if VARYANT.has(a):
		var l: Array = VARYANT[a]
		return l[randi() % l.size()]
	return a

var kutuphane: AnimationLibrary
## Yürüme / koşma animasyonlarının kendi hızı (m/s): ayak kaymasın diye oynatma hızı buna göre ayarlanır.
var dogal_hiz: Dictionary = {}

func _ready() -> void:
	kutuphane = AnimationLibrary.new()
	for anahtar in LISTE:
		var kayit: Array = LISTE[anahtar]
		var an := _yukle(kayit[0], kayit[2], anahtar)
		if an == null:
			push_warning("Animasyon yüklenemedi: " + kayit[0])
			continue
		an.loop_mode = Animation.LOOP_LINEAR if kayit[1] else Animation.LOOP_NONE
		kutuphane.add_animation(anahtar, an)

func _yukle(yol: String, yerinde: bool, anahtar := "") -> Animation:
	var paket = load(yol)
	if paket == null:
		return null
	var sahne: Node = paket.instantiate()
	var oynatici: AnimationPlayer = sahne.find_children("*", "AnimationPlayer", true, false)[0]
	var an: Animation = oynatici.get_animation(oynatici.get_animation_list()[0]).duplicate(true)
	sahne.free()
	if yerinde:
		# Kalçanın yatay hareketini sil: karakter yerinde oynar, hareketi kod verir.
		for t in an.get_track_count():
			if an.track_get_type(t) == Animation.TYPE_POSITION_3D and String(an.track_get_path(t)).ends_with("mixamorig_Hips"):
				var ilk: Vector3 = an.track_get_key_value(t, 0)
				var son: Vector3 = an.track_get_key_value(t, an.track_get_key_count(t) - 1)
				if an.length > 0.0:
					dogal_hiz[anahtar] = Vector2(son.x - ilk.x, son.z - ilk.z).length() / an.length
				for k in an.track_get_key_count(t):
					var v: Vector3 = an.track_get_key_value(t, k)
					an.track_set_key_value(t, k, Vector3(ilk.x, v.y, ilk.z))
	return an

func atak_anahtari(yon: int) -> String:
	return ["atak_tepe", "atak_sol", "atak_sag", "atak_durt"][yon]
