/* Yükleme ekranı ve açılış sırası. engine ve PARCALAR index.html'de tanımlıdır. */
const TURKCE = /^tr/i.test(navigator.language || 'tr');
const IPUCLARI = TURKCE ? [
	'Kalkan duvarı kuran piyade, üstüne koşan orduyu yıpratır.',
	'Uzun koşan asker yorulur. Düşman yaklaşana kadar bekle.',
	'Kırmızı uyarı hangi yöndeyse bloğu o yöne kaydır.',
	'Yükünde farklı yiyecekler olursa askerlerin morali yükselir.',
	'Uzaktaki bir şehre girmeden önce Gözcü gönder.',
	'Hanlarda yoldaş bulabilirsin. Her birinin sevdiği işler farklıdır.',
	'Kuşatmada beklemek de bir silahtır: içeride yemek biterse garnizon erir.',
	'Söz verdiğin lordlar seni hatırlar. Tutmadığın sözleri de.',
	'Ağır savaş atı zırhlıdır ama çamurda yavaşlar.',
	'Kaydını Kampanya yükle → Yedekler sayfasından dosyaya aktarabilirsin.',
] : [
	'Infantry in a shield wall wears down an army that charges it.',
	'Soldiers who run far get tired. Wait until the enemy is close.',
	'Slide your block toward the red warning.',
	'Carrying different kinds of food raises morale.',
	'Send a scout before you march to a distant city.',
	'You can find companions in taverns. Each one values different deeds.',
	'Waiting is a weapon in a siege: a garrison without food melts away.',
	'Lords remember the promises you keep, and the ones you break.',
	'A heavy warhorse is armoured but slow in mud.',
	'You can export your save to a file from Load campaign → Backups.',
];

async function oyunuYukle() {
	const dolu = document.getElementById('yukleme-dolu');
	const yazi = document.getElementById('yukleme-yazi');
	const ipucu = document.getElementById('yukleme-ipucu');
	const toplam = PARCALAR.motor.gz + PARCALAR.oyun.gz;
	const mb = (n) => (n / 1e6).toLocaleString(TURKCE ? 'tr' : 'en', { minimumFractionDigits: 1, maximumFractionDigits: 1 });
	let alinan = 0, inen = 0, sonra = false;
	let sira = Math.floor(Math.random() * IPUCLARI.length);
	const ipucuYaz = () => { ipucu.textContent = IPUCLARI[sira++ % IPUCLARI.length]; };
	ipucuYaz();
	const saat = setInterval(ipucuYaz, 6000);
	function ciz() {
		sonra = false;
		const oran = Math.min(1, alinan / toplam);
		dolu.style.width = (oran * 100).toFixed(1) + '%';
		if (inen === 0 || oran >= 1) {
			yazi.textContent = TURKCE ? 'Açılıyor…' : 'Opening…';
		} else {
			yazi.textContent = (TURKCE ? 'İndiriliyor · ' : 'Downloading · ') + mb(alinan) + ' / ' + mb(toplam) + ' MB · ' + (TURKCE ? '%' : '') + Math.floor(oran * 100) + (TURKCE ? '' : '%');
		}
	}
	function ilerle(n, kovadan) {
		alinan += n;
		if (!kovadan) { inen += n; }
		if (!sonra) { sonra = true; requestAnimationFrame(ciz); }
	}
	ciz();
	try {
		await Yukle.kovaAc();
		const sozler = Yukle.topla([PARCALAR.motor, PARCALAR.oyun], ilerle);
		const paket = Yukle.hazirla(PARCALAR.oyun, sozler[1]).then((v) => engine.preloadFile(v.buffer, 'index.pck'));
		const motor = Yukle.hazirla(PARCALAR.motor, sozler[0]).then((v) => {
			// Motor kendi dosyasını fetch ile ister; hazır olanı ver
			const asil = window.fetch;
			window.fetch = function (adres, secenek) {
				if (String(adres).endsWith('index.wasm')) {
					window.fetch = asil;
					return Promise.resolve(new Response(v, { headers: { 'Content-Type': 'application/wasm' } }));
				}
				return asil.call(window, adres, secenek);
			};
			return engine.init('index');
		});
		await Promise.all([motor, paket]);
	} catch (e) {
		console.error(e);
		setTimeout(yenidenDene, 0);
		throw new Error(TURKCE ? 'Oyun indirilemedi. Bağlantını denetleyip yeniden dene. İnen bölüm yeniden inmez.' : 'The download failed. Check your connection and try again. Finished parts are kept.');
	} finally {
		clearInterval(saat);
	}
	await engine.start();
	setTimeout(muzigiYukle, 3000);
}

/* Ana ekrandan açılan oyunda tarayıcının yenile düğmesi yoktur */
function yenidenDene() {
	const d = document.createElement('button');
	d.id = 'yeniden-dene';
	d.textContent = TURKCE ? 'Yeniden dene' : 'Try again';
	d.onclick = () => window.location.reload();
	document.getElementById('status-notice').appendChild(d);
	window.addEventListener('online', d.onclick);
}

/* Müzik oyunu bekletmez. İnmezse oyun müziksiz sürer, sonraki açılışta yeniden denenir. */
async function muzigiYukle() {
	try {
		const p = PARCALAR.muzik;
		const v = await Yukle.hazirla(p, Yukle.topla([p], () => {})[0]);
		engine.copyToFS('/muzik.pck', v);
		await Yukle.temizle([PARCALAR.motor, PARCALAR.oyun, p]);
	} catch (e) {
		console.warn('müzik', e);
	}
}
