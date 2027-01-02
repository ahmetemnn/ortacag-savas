"""Üç Kıta'daki surlar için modüler modeller. Ölçüler metre, +Y iç avluya bakar.

PYTHONPATH=/yol/bob-main/tools python3 araclar/hisarlar.py assets/hisar
Modellemede Bob, NumPy ve Pillow kullanılır. Oyuna sadece GLB dosyaları girer.
"""
from math import cos, sin, pi, tau, tan
from pathlib import Path
import sys

import numpy as np

from bob_model import Model, PALET, IKI, Z

# Üç ton gövde, iki ton çatı veya sırlı tuğla. Biçim adları mimari.gd ile aynı.
TASLAR = {
    "besik": ("706961", "a99c85", "d8c9a9", "153d52", "296078"),
    "uzun": ("502d25", "915433", "c4824c", "422d2b", "75402b"),
    "duz": ("966040", "d69f63", "ffe0a0", "075456", "138d85"),
    "cadir": ("765340", "ac7c52", "e4b982", "813232", "b64d3a"),
    "dik": ("64655c", "a1a894", "d9d7b9", "12473e", "28705a"),
    "tekne": ("4b5261", "778392", "bfc5c5", "243447", "465570"),
    "blok": ("2e2833", "514550", "887171", "561e32", "a32c30"),
    "sira": ("8c7662", "d0bda1", "fae9cb", "9d392b", "d25f35"),
}


class Hisar(Model):
    def __init__(self, tip):
        super().__init__()
        self.palet = dict(PALET)
        self.palet.update(zip(("koyu", "tas", "acik", "cati", "kiremit"), TASLAR[tip]))

    def kasnak(self, n, alt, ust, yaricap, boya, tepe=None, kapak=False):
        """Yarıçap çokgenin iç teğet çemberinindir. İlk yüz +Y yönünde."""
        def halka(z, r):
            return [(r*sin(a), r*cos(a), z) for a in
                    ((i-.5)*tau/n for i in range(n))]
        a = halka(alt, yaricap/cos(pi/n))
        b = halka(ust, (yaricap if tepe is None else tepe)/cos(pi/n))
        for i in range(n):
            j = (i+1) % n
            c = boya if isinstance(boya, str) else boya[i % len(boya)]
            self.yuz(c, a[j], a[i], b[i], b[j])
        if kapak:
            self.yuz(boya if isinstance(boya, str) else boya[0], *b[::-1])

    def silme(self, n, z, r, h, c="acik", pay=.08):
        self.kasnak(n, z, z+h*.22, r, "koyu", r+pay)
        self.kasnak(n, z+h*.22, z+h*.82, r+pay, c)
        self.kasnak(n, z+h*.82, z+h, r+pay, c, r)

    def yonlu(self, aci, boya, merkez, boy):
        x, y, z = np.array(boy)*.5
        u, v = eksen(aci)
        p = [merkez + i*x*u + j*y*v + k*z*Z for k in IKI
             for i, j in ((-1,-1),(1,-1),(1,1),(-1,1))]
        self.yuz(boya, *p[3::-1])
        self.yuz(boya, *p[4:])
        for i in range(4):
            j = (i+1) % 4
            self.yuz(boya, p[i], p[j], p[j+4], p[i+4])

    def pencere(self, a, r, z, w=.42, h=1.1, aydinlik=False):
        # Söve, koyu içlik ve köşeleri pahlanmış taş açıklık.
        u, v = eksen(a)
        p = (r+.012)*v + z*Z
        for s in IKI:
            self.yonlu(a, "acik", p+s*(w*.5+.047)*u, (.095,.14,h-.01))
        self.yonlu(a,"koyu",p-Z*(h*.5+.045),(w+.38,.24,.12))
        self.yonlu(a,"acik",p+Z*(h*.5+.06),(w+.32,.20,.12))
        self.yuz("cam",p+u*w*.5-Z*h*.5,p-u*w*.5-Z*h*.5,
                 p-u*w*.5+Z*h*.5,p+u*w*.5+Z*h*.5)
        if aydinlik:
            self.yonlu(a,"güneş",p+.023*v,(w*.62,.022,h*.76))
            self.yonlu(a,"ceviz",p+.05*v,(.065,.065,h))
            self.yonlu(a,"ceviz",p+.05*v+Z*h*.14,(w,.07,.064))
        for s in IKI:
            q = p+Z*h*.5+.02*v
            self.yuz("koyu", q+s*w*.5*u, q, q+s*w*.5*u-Z*.21)

    def mazgal(self, n, r, z, adet, boy=.78):
        kesit = 2*(r-.40)*tan(pi/n)
        self.kasnak(n,z,z+.23,r,"koyu",kapak=True)
        self.kasnak(n,z+.23,z+.43,r,"tas",kapak=True)
        for i in range(n):
            a = i*tau/n
            u, v = eksen(a)
            for j in range(adet):
                p = v*(r-.23)+u*kesit*((j+.5)/adet-.5)+Z*(z+.43)
                w = kesit/adet*.58
                self.yonlu(a,"tas",p+Z*boy*.5,(w,.46,boy))
                self.yonlu(a,"acik",p+Z*boy,(w+.06,.54,.12))

    def kulah(self, n, z, r, h, sira, ust=.085):
        # Üst üste binen çatı etekleri.
        self.kasnak(n,z-.22,z-.08,r*.82,"ceviz",r)
        self.kasnak(n,z-.08,z,r,"koyu")
        for i in range(sira):
            a, b = i/sira, (i+1)/sira
            ra = r*(1-a)+ust*a
            rb = r*(1-b)+ust*b
            self.kasnak(n,z+a*h,z+b*h,ra,("kiremit","kiremit","cati","kiremit"),rb,i+1==sira)
            if i+1 < sira:
                self.kasnak(n,z+b*h,z+b*h+.035,rb,"cati",rb+.058)
                self.kasnak(n,z+b*h+.035,z+b*h+.082,rb+.058,"cati",rb-.015)

    def alem(self, z):
        self.kasnak(8,z,z+.24,.14,"pirinç",.083)
        self.kasnak(8,z+.24,z+.37,.083,"altın",.18)
        self.kasnak(8,z+.37,z+.54,.18,"pirinç",.063)
        self.kasnak(8,z+.54,z+.94,.063,"altın",.005,True)


def eksen(a):
    return np.array([cos(a),-sin(a),0]), np.array([sin(a),cos(a),0])


def govde(t, n, r, tip):
    kutuk = tip == "uzun"
    taban = 1.03*r
    t.kasnak(n,0,.36,taban,"koyu")
    t.kasnak(n,.36,1.24,taban,"tas",r)
    t.silme(n,1.24,r,.19)
    # Üç örgü türü. Renk farkları her taş sırasını uzaktan da okunur tutar.
    alt = 1.43
    if kutuk:
        for j in range(12):
            z = alt + j*.4
            t.kasnak(n,z,z+.20,r,"tas",r+.036)
            t.kasnak(n,z+.20,z+.40,r+.036,"meşe",r)
    else:
        for j in range(8):
            z = alt + j*.6
            t.kasnak(n,z,z+.60,r,"koyu" if j == 3 else "tas")
            if n > 4:
                for i in range(j%3,n,4):
                    u, v = eksen(i*tau/n)
                    o = v*(r+.009)+Z*(z+.30)
                    l = r*tan(pi/n)*.52
                    t.yuz("acik" if j == 3 else "koyu",o+u*l-Z*.06,o-u*l-Z*.06,
                          o-u*l+Z*.06,o+u*l+Z*.06)
    t.silme(n,3.23,r,.27,"koyu",.058)
    t.silme(n,6.23,r,.21)
    for j in range(0,n,2 if n >= 8 else 1):
        a = j*tau/n
        t.pencere(a,r+.05 if kutuk else r,2.32,.22,.89)
        t.pencere(a,r+.05 if kutuk else r,4.97,.37,1.13)
    if n == 4:
        for s in IKI:
            for d in IKI:
                for j in range(5):
                    t.kutu("ceviz" if kutuk else ("koyu" if j%2 else "acik"),
                           (s*(r-.114),d*(r-.114),1.91+j*.96),(.39,.39,.958))
        for j in range(4):
            a = j*pi/2
            u,v = eksen(a)
            if kutuk:
                for s in IKI:
                    t.kiris("ceviz",v*(r+.08)+s*u*1.73+Z*3.32,
                            v*(r+.08)+s*u*.38+Z*6.16,.115,4)
            else:
                for s in IKI:
                    t.yonlu(a,"koyu",v*(r+.035)+s*u*1.17+Z*3.8,(.19,.12,4.8))
    # Taş konsollar ve çıkma.
    for i in range(n):
        a = i*tau/n
        u,v = eksen(a)
        for k in ((-1,0,1) if n==4 else (0,)):
            p = v*(r+.092)+Z*6.55+u*k*1.38
            t.yonlu(a,"ceviz" if kutuk else "koyu",p,(.29,.32,.66))
    t.kasnak(n,6.44,6.88,r,"ceviz" if kutuk else "koyu",r+.21)
    t.kasnak(n,6.88,7.08,r+.21,"acik")
    t.kasnak(n,7.08,7.16,r+.21,"koyu",kapak=True)


def galeri(t,n,r,ahsap):
    # Açık üst katın arkasında korunaklı dar bir oda var.
    t.kasnak(n,7.16,8.45,r*.77,"katran" if ahsap else "koyu")
    t.kasnak(n,7.16,7.58,r+.10,"meşe" if ahsap else "tas",kapak=True)
    t.silme(n,7.5,r+.10,.14,"bal" if ahsap else "acik")
    for i in range(n):
        a = i*tau/n
        u,v = eksen(a)
        adet = 3 if n == 4 else 1
        for k in range(adet):
            x = (k-(adet-1)*.5)*(r+.32)*2*tan(pi/n)/adet
            t.yonlu(a, "ceviz" if ahsap else "tas",
                    v*(r+.055)+u*x+Z*7.98,(.22,.23,1.01))
    t.kasnak(n,8.384,8.56,r+.17,"ceviz" if ahsap else "tas",kapak=True)


def kule(tip):
    t = Hisar(tip)
    n = {"besik":12,"dik":10,"blok":8,"cadir":8}.get(tip,4)
    r = 1.92 if n>4 else 1.87
    govde(t,n,r,tip)
    if tip in ("besik","dik","blok"):
        galeri(t,n,r,tip=="dik")
        if tip == "besik":
            t.kulah(n,8.64,2.44,3.16,4)
            t.alem(11.8)
        elif tip == "dik":
            t.kulah(n,8.7,2.36,2.13,3,.74)
            t.kasnak(n,10.83,11.42,.69,"koyu")
            t.silme(n,10.96,.69,.17,"acik")
            t.kulah(n,11.45,1.19,2.19,3)
            t.alem(13.64)
        else:
            t.kulah(n,8.74,2.35,4.4,4)
            for j in range(4):
                p = eksen(pi*j/2)[1]*2.03
                t.kiris("koyu",p+Z*8.29,p+Z*9.74,.37,5,.17)
                t.kiris("kiremit",p+Z*9.7,p+Z*10.41,.22,5,.006)
            t.alem(13.14)
    elif tip in ("uzun","tekne"):
        galeri(t,n,r,True)
        t.kulah(4,8.67,2.39,2.76 if tip=="uzun" else 1.98,3,.28)
        if tip == "tekne":
            t.kasnak(4,10.24,11.32,.56,"ceviz")
            for j in range(4):
                t.pencere(j*pi/2,.56,10.84,.49,.58,True)
            t.kulah(4,11.46,.85,.94,2)
            t.alem(12.4)
        else:
            t.alem(11.43)
            for i in IKI:
                t.kiris("acik",(0,.62*i,11.03),(0,-.64*i,11.9),.083,5)
    elif tip == "cadir":
        t.mazgal(8,r+.13,7.16,1,.61)
        t.kasnak(8,7.56,8.81,1.44,"keten")
        t.silme(8,8.02,1.44,.18,"kızıl")
        t.kulah(8,8.90,1.79,1.62,2)
        t.alem(10.52)
    else:
        t.kasnak(4,7.16,8.50,r+.08,"tas")
        for j in range(4):
            a = pi*j/2
            t.pencere(a,r+.08,7.85,.56,.82,True)
            for s in IKI:
                u,v = eksen(a)
                t.yonlu(a,"koyu",u*s*1.31+v*(r+.094)+Z*7.83,(.22,.05,.72))
        t.silme(4,8.31,r+.08,.20,"kiremit")
        t.mazgal(4,r+.21,8.51,3,.67 if tip=="sira" else .9)
        if tip == "sira":
            t.kasnak(4,8.92,9.57,1.03,"acik")
            t.kulah(4,9.69,1.45,1.12,3)
            t.alem(10.81)
        else:
            t.kasnak(12,8.89,9.26,1.42,"cati")
            for i in range(5):
                t.kasnak(12,9.26+1.38*sin(pi*i/10),9.26+1.38*sin(pi*(i+1)/10),
                         1.42*cos(pi*i/10),"kiremit",max(.06,1.42*cos(pi*(i+1)/10)))
            t.alem(10.64)
    return t


def blok(t, boya, kesit, arka, on):
    """Dışbükey ön kesiti derinlik boyunca uzat. Kesit sırası XZ düzleminde saat yönü."""
    for j in range(len(kesit)):
        x,z = kesit[j-1]
        u,w = kesit[j]
        t.yuz(boya, (x,arka,z),(u,arka,w),(u,on,w),(x,on,z))
    t.yuz(boya, *((x,on,z) for x,z in kesit))
    t.yuz(boya, *((x,arka,z) for x,z in kesit[::-1]))


def rozet(t, y, z, r, arka):
    # Renkli emayenin üzerinde iki farklı eğimli yüzü olan sekiz kollu yıldız.
    yon = 1 if y>0 else -1
    def p(a, boy, h):
        return (r*boy*sin(a), y+h*yon, z+r*boy*cos(a))
    for i in range(8):
        a,b = i*tau/8,(i+1)*tau/8
        t.yuz("pirinç",p(a,1,0),p(a,1,.11),p(b,1,.11),p(b,1,0))
        t.yuz("altın",p(a,1,.11),p(a,.86,.15),p(b,.86,.15),p(b,1,.11))
        t.yuz(arka,p(a,.86,.15),p(0,0,.15),p(b,.86,.15))
        for s in IKI:
            t.yuz("güneş" if s==1 else "pirinç",p(0,0,.28),p(a,.8,.16),p(a+s*pi/8,.33,.16))


def fener(t, x, y, z):
    c = np.array([x,y,z])
    yon = 1 if y>0 else -1
    t.kutu("demir", c+Z*.70+(0,-.22*yon,0), (.12,.65,.09))
    t.kiris("demir",c+Z*.68,c+Z*.39,.041,5)
    t.kiris("pirinç",c+Z*.43,c+Z*.26,.05,6,.26)
    t.kiris("fener",c+Z*.26,c-Z*.22,.20,6,.14)
    t.kiris("pirinç",c-Z*.32,c-Z*.20,.075,6,.19)


def kanat(t, s, acik):
    """Aynı meşe kanat, şehirde içerideki duvara katlanır, savaşta geçidi kapatır."""
    a = -s*pi/2 if acik else 0
    u,v = eksen(a)
    w = 2.78 if acik else 3.19
    h = 3.4 if acik else 3.5
    merkez = np.array([s*3.39,1.46,0.]) if acik else np.array([s*1.602,0.,-1.75])
    def p(x,y,z):
        return merkez + x*u + y*v + z*Z
    for j in range(8):
        x = (j-3.5)*w/8
        t.yonlu(a,("meşe","kestane","meşe","ceviz")[j%4],p(x,0,h*.5),(w/8-.012,.30,h))
    for d in IKI:
        t.yonlu(a,"ceviz",p(d*(w/2-.094),0,h*.5),(.18,.38,h-.03))
    for z in (.26,h/2,h-.26):
        t.yonlu(a,"demir",p(0,0,z),(w,.425,.19))
        for j in ((-1,1) if acik else (-1,0,1)):
            x = (w*.5-.2)*j
            t.kiris("pirinç",p(x,.21,z),p(x,.26,z),.064,5,.045)
    if not acik:
        for sira in (-1,1):
            q = p(-s*1.04,sira*.218,1.74)
            t.kiris("pirinç",q,q+sira*v*.072,.192,8,.14)
            q = q+v*sira*.08-Z*.18
            for j in range(8):
                def halka(i):
                    return q+.163*(Z*cos(i*pi/4)+u*sin(i*pi/4))
                t.kiris("altın", halka(j),halka(j+1),.038,4,kapak=False)
        for z in (.97,2.49):
            for d in IKI:
                t.kiris("sedir",p(-s*1.39,d*.163,z-.58),p(s*1.39,d*.163,z+.58),.105,4)


def kusatma_kapisi():
    t = Hisar("besik")
    for s in IKI:
        kanat(t,s,False)
    return t


def tas_kapi(t, dogu):
    # Kemer, duvarın içinde gerçek bir boşluktur. Kilit taşı ve söveler öne çıkar.
    def yay(a, k=0.):
        return ((3.18+k)*cos(a),3.15+(2.18+k)*sin(a)+(.58*sin(a)**2*(1-abs(cos(a))) if dogu else 0))
    for s in IKI:
        t.kutu("tas", (s*3.69,0,1.575),(1.02,2.30,3.15))
        for j in range(6):
            t.kutu("acik" if j%2 else "koyu",(s*3.45,0,.2625+j*.525),(.58,2.57,.509))
        t.kutu("acik",(s*3.48,0,3.08),(.74,2.78,.22))
        t.kutu("koyu",(s*3.69,0,5.065),(1.02,2.30,3.83))
    n = 16
    for j in range(n):
        a,b = pi*j/n,pi*(j+1)/n
        x,z = yay(a)
        u,w = yay(b)
        blok(t,"tas",[(x,z),(u,w),(u,6.98),(x,6.98)],-1.15,1.15)
        c = ("acik" if j%2 else "cati") if dogu else ("acik" if j%3 else "koyu")
        blok(t,c,[yay(a+.002,-.048),yay(b-.002,-.048),yay(b-.002,.47),yay(a+.002,.47)],-1.31,1.31)
        blok(t,"pirinç" if dogu else "acik",[yay(a,.47),yay(b,.47),yay(b,.54),yay(a,.54)],-1.35,1.35)
    for s in IKI:
        rozet(t,s*1.36,6.33,.77 if dogu else .64,"çini" if dogu else "deniz")
        for x in IKI:
            fener(t,2.49*x,s*1.67,5.37)
            for i in range(3):
                t.kutu("koyu",(x*(1.26+i*.47),s*1.16,6.14),(.16,.08,.51))
            t.kutu("acik",(x*1.73,s*1.19,6.47),(1.49,.24,.093))
    t.kutu("koyu",(0,0,6.92),(8.35,2.58,.18))
    t.kutu("acik",(0,0,7.08),(8.40,2.70,.16))
    for j in range(7):
        x = (j-3)*1.16
        for s in IKI:
            t.kutu("tas",(x,.98*s,7.48),(.68,.57,.69))
            t.kutu("kiremit" if dogu else "acik",(x,.98*s,7.86),(.80,.68,.14))
    # Yukarı çekili demir parmaklık avlu açıklığını korur.
    for i in range(-5,6):
        x = i*.50
        z = 4.64 - .132*x*x
        t.kutu("demir",(x,0,z+.75),(.106,.145,1.54))
        t.kiris("demir",(x,0,z+.01),(x,0,z-.195),.11,4,.007)
    t.kutu("demir",(0,0,4.86),(5.60,.18,.135))


def kutuk_kapi(t):
    for s in IKI:
        for i in range(2):
            t.kutu("ceviz",(s*(3.48+.38*i),0,2.08),(.4,2.35,4.16))
        for j in range(4):
            t.kutu("demir",(s*3.68,0,.52+1.1*j),(.89,2.42,.14))
    t.kutu("ceviz",(0,0,4.19),(8.66,2.74,.44))
    for i in range(6):
        t.kutu("meşe" if i%2 else "kestane",(0,0,4.61+.39*i),(8.67,2.36,.37))
    for s in IKI:
        rozet(t,s*1.41,5.74,.77,"bordo")
        for d in IKI:
            t.kiris("meşe",(s*3.32,d,2.97),(s*2.04,d,4.19),.185,5)
            t.kutu("ceviz",(s*3.31,d*1.23,5.58),(.22,.29,2.48))
            for j in IKI:
                t.kiris("ceviz",(s*.69,1.24*d,5.55+j*1.08),(s*3.34,d*1.24,5.55-j*1.08),.134,4)
            fener(t,s*2.65,d*1.69,5.49)
        t.kutu("ceviz",(0,s*1.17,6.78),(8.61,.35,.25))
        for i in range(3):
            y,z = s*(1.72-i*.55),6.82+i*.29
            t.yuz("cati" if i%2 else "kiremit", (-4.27,y,z),(4.27,y,z),
                  (4.27,y-s*.59,z+.34),(-4.27,y-s*.59,z+.34))
    for i in range(-4,5):
        t.kiris("bal",(i,0,7.68),(i,1.69,6.84),.075,4)
        t.kiris("bal",(i,0,7.68),(i,-1.69,6.84),.075,4)
    t.kutu("ceviz",(0,0,7.75),(8.58,.24,.19))


def kapi(tip):
    t = Hisar(tip)
    if tip == "uzun":
        kutuk_kapi(t)
    else:
        tas_kapi(t,tip=="duz")
    for s in IKI:
        kanat(t,s,True)
    return t


def modeller():
    for tip in TASLAR:
        yield "kule_"+tip, kule(tip)
    for tip in ("besik","duz","uzun"):
        yield "kapi_"+tip, kapi(tip)
    yield "kusatma_kapisi", kusatma_kapisi()


if __name__ == "__main__":
    hedef = Path(sys.argv[1])
    hedef.mkdir(parents=True,exist_ok=True)
    for ad,t in modeller():
        t.yaz(ad,hedef/(ad+".glb"))
