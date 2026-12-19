# Hata takibi

## Açık inceleme

Fiziksel cihazda kanat ve koruma emirleri henüz doğrulanmadı. [Kontrol adımları](YOL_HARITASI.md) tamamlandığında sonucu kaydet. Bir sorun tekrarlanırsa sürüm, cihaz, adımlar, beklenen davranış ve gözlenen sonucu ekle.

## Düzeltilenler

**0.22.0 · Atlı oyuncu yaya sayılıyordu.** Düşman okçularına 15 m mesafedeki oyuncu ata bindiğinde komutan artık canlı bineği dikkate alıyor. Oyuncu inince boş at hesaba katılmıyor. [Komutan testi](araclar/komutan_test.gd) içindeki `_binici` senaryosu bu geçişi denetliyor.

**0.22.1 · Hızlı emir yanlış gruba gidiyordu.** Grup ve emir aynı karede seçildiğinde önceki gruba emir veriliyordu. Grup seçimi artık önce işleniyor. [Meydan testi](araclar/meydan_test.gd) içindeki `_panel` senaryosu hem süvariye takip hem piyadeye ilerleme emrini denetliyor. Panel etkin manevra sırasında yanıltıcı “Tut” etiketini göstermiyor.
