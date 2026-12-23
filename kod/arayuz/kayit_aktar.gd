class_name KayitAktar
extends RefCounted
## Kaydı dosyaya çıkarma ve dosyadan alma (0.98). Web'de indirme ve tarayıcının kendi dosya seçicisi kullanılır.

const EN_BUYUK := 3_000_000  # gerçek kayıtlar 0,1-0,4 MB
const UZANTI := "ortacag"

static func dosya_adi(oz: Dictionary) -> String:
	var ad := ""
	for c in String(oz.get("ad", "kayit")).to_lower():
		ad += {"ç": "c", "ğ": "g", "ı": "i", "ö": "o", "ş": "s", "ü": "u"}.get(c, c if c >= "a" and c <= "z" or c >= "0" and c <= "9" else "-")
	return "ortacag-%s-gun%d.%s" % [ad.left(20).trim_prefix("-").trim_suffix("-"), int(oz.get("gun", 1)), UZANTI]

## Döner: oyuncuya gösterilecek sonuç
static func cikar(y: int) -> String:
	var v := Kampanya.kayit_baytlari(y)
	if v.is_empty():
		return "Bu yuvada aktarılacak sağlam kayıt yok."
	var ad := dosya_adi(Kampanya.yuva_ozeti(y))
	if OS.has_feature("web"):
		var yazi := JSON.stringify([ad, Ceviri.y("Kaydet ya da paylaş"), Ceviri.y("Kapat"), Ceviri.y("Sonra dosyanın yerinde olduğunu kontrol et.")])
		JavaScriptBridge.eval(WEB_CIKAR % [yazi, JSON.stringify(Marshalls.raw_to_base64(v))], true)
		return "Dosya hazır: %s" % ad
	var yer := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join(ad)
	var f := FileAccess.open(yer, FileAccess.WRITE)
	if f == null:
		yer = "user://" + ad
		f = FileAccess.open(yer, FileAccess.WRITE)
	if f == null or not f.store_buffer(v):
		return "Dosya yazılamadı."
	f.close()
	return "Kaydedildi: %s" % ProjectSettings.globalize_path(yer)

## Safari paylaşma ve indirmeye gerçek dokunuşla izin verir: düğme sayfanın kendisindedir. Adres bir dakika açık kalır.
const WEB_CIKAR := "(function(){var y=%s,h=atob(%s),n=h.length,b=new Uint8Array(n);while(n--)b[n]=h.charCodeAt(n);var f=new File([b],y[0],{type:'application/octet-stream'});var k=document.createElement('div');k.style.cssText='position:fixed;inset:0;z-index:9999;background:#1a120b;color:#ffdb8c;display:flex;flex-direction:column;gap:18px;align-items:center;justify-content:center;font:20px sans-serif;text-align:center';var t=document.createElement('div');t.textContent=y[0]+' · '+y[3];var a=document.createElement('button');a.textContent=y[1];a.style.cssText='font-size:20px;padding:12px 28px';a.onclick=function(){var indir=function(){var u=URL.createObjectURL(f),l=document.createElement('a');l.href=u;l.download=y[0];document.body.appendChild(l);l.click();l.remove();setTimeout(function(){URL.revokeObjectURL(u)},60000)};if(navigator.maxTouchPoints>0&&navigator.canShare&&navigator.canShare({files:[f]}))navigator.share({files:[f]}).catch(function(e){if(e.name!='AbortError')indir()});else indir()};var c=document.createElement('button');c.textContent=y[2];c.style.cssText='font-size:18px;padding:10px 24px';c.onclick=function(){k.remove()};k.appendChild(t);k.appendChild(a);k.appendChild(c);document.body.appendChild(k)})()"

static var _istek := 0

## Dosya seçtirir; bitince bitti.call(hata ya da "") çağrılır. Vazgeçilirse çağrılmaz.
static func al(dugum: Node, y: int, bitti: Callable) -> void:
	if OS.has_feature("web"):
		_web_al(dugum, y, bitti)
		return
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		bitti.call("Bu cihazda dosya seçilemiyor.")
		return
	DisplayServer.file_dialog_show("", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, ["*." + UZANTI], func(secildi: bool, yollar: PackedStringArray, _s: int):
		if secildi and not yollar.is_empty():
			var f := FileAccess.open(yollar[0], FileAccess.READ)
			var h := "Dosya okunamadı." if f == null or f.get_length() > EN_BUYUK else Kampanya.kayit_al(y, f.get_buffer(f.get_length()))
			bitti.call.call_deferred(h))

## Safari dosya seçiciyi yalnız gerçek dokunuşla açar: düğme sayfanın kendisinde gösterilir.
static func _web_al(dugum: Node, y: int, bitti: Callable) -> void:
	_istek += 1
	var no := _istek
	var yazi := JSON.stringify([Ceviri.y("Kayıt dosyasını seç"), Ceviri.y("Vazgeç")])
	JavaScriptBridge.eval("(function(){var y=%s,no=%d,s=function(v){if(window.__kno===no)window.__kayit=v};window.__kno=no;window.__kayit='';var k=document.createElement('div');k.style.cssText='position:fixed;inset:0;z-index:9999;background:#1a120b;color:#ffdb8c;display:flex;flex-direction:column;gap:18px;align-items:center;justify-content:center;font:20px sans-serif';var t=document.createElement('div');t.textContent=y[0];var i=document.createElement('input');i.type='file';i.style.cssText='font-size:18px;color:#fff';i.onchange=function(){var f=i.files[0];if(!f)return;if(f.size>%d){s('!');k.remove();return}var r=new FileReader();r.onload=function(){s(String(r.result).split(',')[1]||'!');k.remove()};r.onerror=function(){s('!');k.remove()};r.readAsDataURL(f)};var b=document.createElement('button');b.textContent=y[1];b.style.cssText='font-size:18px;padding:10px 24px';b.onclick=function(){s('-');k.remove()};k.appendChild(t);k.appendChild(i);k.appendChild(b);document.body.appendChild(k)})()" % [yazi, no, EN_BUYUK], true)
	while is_instance_valid(dugum) and dugum.is_inside_tree() and no == _istek:
		await dugum.get_tree().create_timer(0.3, true, false, true).timeout
		if no != _istek:
			return
		var v := str(JavaScriptBridge.eval("window.__kayit", true))
		if v == "-":
			return
		if v == "!":
			bitti.call("Dosya okunamadı.")
			return
		if v != "" and v != "<null>":
			JavaScriptBridge.eval("window.__kayit=''", true)
			bitti.call(Kampanya.kayit_al(y, Marshalls.base64_to_raw(v)))
			return
