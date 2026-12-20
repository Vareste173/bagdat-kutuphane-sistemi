# BAG-6/BAG-30: katalog örnek verisini (sql/02_modul2/02_seed.sql ve data/kitaplar.csv) deterministik olarak üretir.
# Kullanım (depo kökünden): python3 tools/uret_katalog.py  (sabit tohum: aynı çıktı)
import random, csv, os
OUT=os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
A = {  # tam ad: (ad, soyad, doğum, ölüm, uyruk)
"Orhan Pamuk":("Orhan","Pamuk",1952,None,"Türk"),
"Yaşar Kemal":("Yaşar","Kemal",1923,2015,"Türk"),
"Sabahattin Ali":("Sabahattin","Ali",1907,1948,"Türk"),
"Oğuz Atay":("Oğuz","Atay",1934,1977,"Türk"),
"Ahmet Hamdi Tanpınar":("Ahmet Hamdi","Tanpınar",1901,1962,"Türk"),
"Nazım Hikmet Ran":("Nazım Hikmet","Ran",1902,1963,"Türk"),
"Orhan Veli Kanık":("Orhan Veli","Kanık",1914,1950,"Türk"),
"Sait Faik Abasıyanık":("Sait Faik","Abasıyanık",1906,1954,"Türk"),
"Peyami Safa":("Peyami","Safa",1899,1961,"Türk"),
"Halide Edib Adıvar":("Halide Edib","Adıvar",1884,1964,"Türk"),
"Reşat Nuri Güntekin":("Reşat Nuri","Güntekin",1889,1956,"Türk"),
"Elif Şafak":("Elif","Şafak",1971,None,"Türk"),
"Latife Tekin":("Latife","Tekin",1957,None,"Türk"),
"Orhan Kemal":("Orhan","Kemal",1914,1970,"Türk"),
"Fyodor Dostoyevski":("Fyodor","Dostoyevski",1821,1881,"Rus"),
"Lev Tolstoy":("Lev","Tolstoy",1828,1910,"Rus"),
"Anton Çehov":("Anton","Çehov",1860,1904,"Rus"),
"Franz Kafka":("Franz","Kafka",1883,1924,"Çek"),
"George Orwell":("George","Orwell",1903,1950,"İngiliz"),
"Aldous Huxley":("Aldous","Huxley",1894,1963,"İngiliz"),
"Ray Bradbury":("Ray","Bradbury",1920,2012,"Amerikalı"),
"Isaac Asimov":("Isaac","Asimov",1920,1992,"Amerikalı"),
"Gabriel García Márquez":("Gabriel","García Márquez",1927,2014,"Kolombiyalı"),
"Albert Camus":("Albert","Camus",1913,1960,"Fransız"),
"Jean-Paul Sartre":("Jean-Paul","Sartre",1905,1980,"Fransız"),
"Victor Hugo":("Victor","Hugo",1802,1885,"Fransız"),
"Jane Austen":("Jane","Austen",1775,1817,"İngiliz"),
"Charles Dickens":("Charles","Dickens",1812,1870,"İngiliz"),
"Stefan Zweig":("Stefan","Zweig",1881,1942,"Avusturyalı"),
"Paulo Coelho":("Paulo","Coelho",1947,None,"Brezilyalı"),
"Carl Sagan":("Carl","Sagan",1934,1996,"Amerikalı"),
"Stephen Hawking":("Stephen","Hawking",1942,2018,"İngiliz"),
"Richard Feynman":("Richard","Feynman",1918,1988,"Amerikalı"),
"Yuval Noah Harari":("Yuval Noah","Harari",1976,None,"İsrailli"),
"Friedrich Nietzsche":("Friedrich","Nietzsche",1844,1900,"Alman"),
"Jean-Jacques Rousseau":("Jean-Jacques","Rousseau",1712,1778,"Fransız"),
"Niccolò Machiavelli":("Niccolò","Machiavelli",1469,1527,"İtalyan"),
"İlber Ortaylı":("İlber","Ortaylı",1947,None,"Türk"),
"Halil İnalcık":("Halil","İnalcık",1916,2016,"Türk"),
"Abraham Silberschatz":("Abraham","Silberschatz",1952,None,"Amerikalı"),
"Ramez Elmasri":("Ramez","Elmasri",None,None,"Amerikalı"),
"Shamkant Navathe":("Shamkant","Navathe",None,None,"Amerikalı"),
"C. J. Date":("C. J.","Date",1941,None,"İngiliz"),
"Thomas H. Cormen":("Thomas H.","Cormen",None,None,"Amerikalı"),
"Donald Knuth":("Donald","Knuth",1938,None,"Amerikalı"),
}
T=[ # (başlık, [yazarlar], yaprak kategori, yıl)
("Kara Kitap",["Orhan Pamuk"],"Türk Romanı",1990),("Benim Adım Kırmızı",["Orhan Pamuk"],"Türk Romanı",1998),
("Kar",["Orhan Pamuk"],"Türk Romanı",2002),("Masumiyet Müzesi",["Orhan Pamuk"],"Türk Romanı",2008),
("Cevdet Bey ve Oğulları",["Orhan Pamuk"],"Türk Romanı",1982),
("İnce Memed",["Yaşar Kemal"],"Türk Romanı",1955),("Yer Demir Gök Bakır",["Yaşar Kemal"],"Türk Romanı",1963),
("Ölmez Otu",["Yaşar Kemal"],"Türk Romanı",1968),
("Kürk Mantolu Madonna",["Sabahattin Ali"],"Türk Romanı",1943),("İçimizdeki Şeytan",["Sabahattin Ali"],"Türk Romanı",1940),
("Kuyucaklı Yusuf",["Sabahattin Ali"],"Türk Romanı",1937),
("Tutunamayanlar",["Oğuz Atay"],"Türk Romanı",1971),("Tehlikeli Oyunlar",["Oğuz Atay"],"Türk Romanı",1973),
("Bir Bilim Adamının Romanı",["Oğuz Atay"],"Türk Romanı",1975),
("Huzur",["Ahmet Hamdi Tanpınar"],"Türk Romanı",1949),("Saatleri Ayarlama Enstitüsü",["Ahmet Hamdi Tanpınar"],"Türk Romanı",1954),
("Mahur Beste",["Ahmet Hamdi Tanpınar"],"Türk Romanı",1975),
("Dokuzuncu Hariciye Koğuşu",["Peyami Safa"],"Türk Romanı",1930),("Fatih-Harbiye",["Peyami Safa"],"Türk Romanı",1931),
("Sinekli Bakkal",["Halide Edib Adıvar"],"Türk Romanı",1936),("Ateşten Gömlek",["Halide Edib Adıvar"],"Türk Romanı",1922),
("Çalıkuşu",["Reşat Nuri Güntekin"],"Türk Romanı",1922),("Yaprak Dökümü",["Reşat Nuri Güntekin"],"Türk Romanı",1939),
("Aşk",["Elif Şafak"],"Türk Romanı",2009),("Baba ve Piç",["Elif Şafak"],"Türk Romanı",2006),("Mahrem",["Elif Şafak"],"Türk Romanı",2000),
("Sevgili Arsız Ölüm",["Latife Tekin"],"Türk Romanı",1983),("Berci Kristin Çöp Masalları",["Latife Tekin"],"Türk Romanı",1984),
("Bereketli Topraklar Üzerinde",["Orhan Kemal"],"Türk Romanı",1954),("Murtaza",["Orhan Kemal"],"Türk Romanı",1952),
("Suç ve Ceza",["Fyodor Dostoyevski"],"Dünya Romanı",1866),("Karamazov Kardeşler",["Fyodor Dostoyevski"],"Dünya Romanı",1880),
("Budala",["Fyodor Dostoyevski"],"Dünya Romanı",1869),
("Anna Karenina",["Lev Tolstoy"],"Dünya Romanı",1877),("Savaş ve Barış",["Lev Tolstoy"],"Dünya Romanı",1869),
("Dava",["Franz Kafka"],"Dünya Romanı",1925),("Dönüşüm",["Franz Kafka"],"Dünya Romanı",1915),("Şato",["Franz Kafka"],"Dünya Romanı",1926),
("Yabancı",["Albert Camus"],"Dünya Romanı",1942),("Veba",["Albert Camus"],"Dünya Romanı",1947),
("Bulantı",["Jean-Paul Sartre"],"Dünya Romanı",1938),
("Yüzyıllık Yalnızlık",["Gabriel García Márquez"],"Dünya Romanı",1967),("Kolera Günlerinde Aşk",["Gabriel García Márquez"],"Dünya Romanı",1985),
("Sefiller",["Victor Hugo"],"Dünya Romanı",1862),("Notre Dame'ın Kamburu",["Victor Hugo"],"Dünya Romanı",1831),
("Gurur ve Önyargı",["Jane Austen"],"Dünya Romanı",1813),
("Büyük Umutlar",["Charles Dickens"],"Dünya Romanı",1861),("Oliver Twist",["Charles Dickens"],"Dünya Romanı",1838),
("Bir Kadının Hayatından Yirmi Dört Saat",["Stefan Zweig"],"Dünya Romanı",1927),("Satranç",["Stefan Zweig"],"Dünya Romanı",1942),
("Simyacı",["Paulo Coelho"],"Dünya Romanı",1988),("Hayvan Çiftliği",["George Orwell"],"Dünya Romanı",1945),
("Semaver",["Sait Faik Abasıyanık"],"Türk Öyküsü",1936),("Lüzumsuz Adam",["Sait Faik Abasıyanık"],"Türk Öyküsü",1948),
("Alemdağ'da Var Bir Yılan",["Sait Faik Abasıyanık"],"Türk Öyküsü",1954),
("6 Numaralı Koğuş",["Anton Çehov"],"Dünya Öyküsü",1892),("Bir Memurun Ölümü ve Diğer Öyküler",["Anton Çehov"],"Dünya Öyküsü",1883),
("Amok Koşucusu",["Stefan Zweig"],"Dünya Öyküsü",1922),
("Memleketimden İnsan Manzaraları",["Nazım Hikmet Ran"],"Türk Şiiri",1966),("Kuvâyi Milliye",["Nazım Hikmet Ran"],"Türk Şiiri",1968),
("Garip",["Orhan Veli Kanık"],"Türk Şiiri",1941),("Vazgeçemediğim",["Orhan Veli Kanık"],"Türk Şiiri",1945),
("Zamanın Kısa Tarihi",["Stephen Hawking"],"Fizik ve Astronomi",1988),("Kara Delikler ve Bebek Evrenler",["Stephen Hawking"],"Fizik ve Astronomi",1993),
("Kozmos",["Carl Sagan"],"Fizik ve Astronomi",1980),("Soluk Mavi Nokta",["Carl Sagan"],"Fizik ve Astronomi",1994),
("Elbette Eğleniyorsunuz Bay Feynman!",["Richard Feynman"],"Fizik ve Astronomi",1985),("Altı Kolay Parça",["Richard Feynman"],"Fizik ve Astronomi",1994),
("Sapiens",["Yuval Noah Harari"],"Popüler Bilim",2011),("Homo Deus",["Yuval Noah Harari"],"Popüler Bilim",2015),
("21. Yüzyıl İçin 21 Ders",["Yuval Noah Harari"],"Popüler Bilim",2018),("Cennetin Ejderhaları",["Carl Sagan"],"Popüler Bilim",1977),
("Veritabanı Sistemleri Kavramları",["Abraham Silberschatz"],"Veritabanı Sistemleri",2019),
("Veritabanı Sistemlerinin Temelleri",["Ramez Elmasri","Shamkant Navathe"],"Veritabanı Sistemleri",2015),
("Veritabanı Sistemlerine Giriş",["C. J. Date"],"Veritabanı Sistemleri",2003),
("Algoritmalara Giriş",["Thomas H. Cormen"],"Algoritmalar",2009),("Bilgisayar Programlama Sanatı",["Donald Knuth"],"Algoritmalar",1968),
("İmparatorluğun En Uzun Yüzyılı",["İlber Ortaylı"],"Türk ve Osmanlı Tarihi",1983),
("Osmanlı'yı Yeniden Keşfetmek",["İlber Ortaylı"],"Türk ve Osmanlı Tarihi",2006),
("Gelenekten Geleceğe",["İlber Ortaylı"],"Türk ve Osmanlı Tarihi",2000),
("Osmanlı İmparatorluğu: Klasik Çağ",["Halil İnalcık"],"Türk ve Osmanlı Tarihi",1973),
("Devlet-i Aliyye",["Halil İnalcık"],"Türk ve Osmanlı Tarihi",2009),
("İnsanlığın Yıldızlaştığı Anlar",["Stefan Zweig"],"Dünya Tarihi",1927),("Magellan",["Stefan Zweig"],"Dünya Tarihi",1938),
("Böyle Buyurdu Zerdüşt",["Friedrich Nietzsche"],"Modern Felsefe",1883),("Ahlakın Soykütüğü",["Friedrich Nietzsche"],"Modern Felsefe",1887),
("Varoluşçuluk",["Jean-Paul Sartre"],"Modern Felsefe",1946),("Sisyphos Söyleni",["Albert Camus"],"Modern Felsefe",1942),
("Prens",["Niccolò Machiavelli"],"Siyaset Felsefesi",1532),("Toplum Sözleşmesi",["Jean-Jacques Rousseau"],"Siyaset Felsefesi",1762),
("İnsanlar Arasındaki Eşitsizliğin Kaynağı",["Jean-Jacques Rousseau"],"Siyaset Felsefesi",1755),
("1984",["George Orwell"],"Bilim Kurgu",1949),("Cesur Yeni Dünya",["Aldous Huxley"],"Bilim Kurgu",1932),
("Fahrenheit 451",["Ray Bradbury"],"Bilim Kurgu",1953),("Marslı Günlükleri",["Ray Bradbury"],"Bilim Kurgu",1950),
("Ben, Robot",["Isaac Asimov"],"Bilim Kurgu",1950),("Çelik Mağaralar",["Isaac Asimov"],"Bilim Kurgu",1954),
("Vakıf",["Isaac Asimov"],"Bilim Kurgu",1951),("Vakıf ve İmparatorluk",["Isaac Asimov"],"Bilim Kurgu",1952),
("İkinci Vakıf",["Isaac Asimov"],"Bilim Kurgu",1953),
]
TREE={"Edebiyat":{"Roman":["Türk Romanı","Dünya Romanı","Bilim Kurgu"],"Öykü":["Türk Öyküsü","Dünya Öyküsü"],"Şiir":["Türk Şiiri"]},
"Bilim ve Teknoloji":{"Doğa Bilimleri":["Fizik ve Astronomi","Popüler Bilim"],"Bilgisayar Bilimleri":["Veritabanı Sistemleri","Algoritmalar"]},
"Sosyal Bilimler":{"Tarih":["Türk ve Osmanlı Tarihi","Dünya Tarihi"],"Felsefe":["Modern Felsefe","Siyaset Felsefesi"]}}
PUBS=["İş Bankası Kültür Yayınları","Yapı Kredi Yayınları","Can Yayınları","Doğan Kitap","Everest Yayınları",
"İletişim Yayınları","Remzi Kitabevi","Alfa Yayınları","Pegasus Yayınları","Nobel Akademik Yayıncılık"]
assert len(T)==100, len(T)
used={a for t in T for a in t[1]}; assert used<=set(A), used-set(A)
unused=set(A)-used; assert not unused, unused
leaf2path={}
for l1,d in TREE.items():
    for l2,ls in d.items():
        for l3 in ls: leaf2path[l3]=f"{l1} > {l2} > {l3}"
assert all(t[2] in leaf2path for t in T)
rng=random.Random(42)
def isbn13(seq):
    d=[int(c) for c in "978605"+f"{seq:06d}"]
    s=sum(x*(1 if i%2==0 else 3) for i,x in enumerate(d)); c=(10-s%10)%10
    return f"978-605-{seq:06d}-{c}"
rows=[]
for i,(ti,au,leaf,yil) in enumerate(T):
    rows.append(dict(isbn=isbn13(100001+i),baslik=ti,yazarlar=au,yayinevi=PUBS[(i*7+3)%10],leaf=leaf,yil=yil,sayfa=rng.randint(110,720)))
assert len({r['isbn'] for r in rows})==100
q=lambda s:"'"+s.replace("'","''")+"'"
n=lambda v:"NULL" if v is None else str(v)
L=[]
L.append("""-- =====================================================================
-- BAG-6 | Modül 2 örnek veri (100 kitap, 44 yazar, 10 yayınevi, 3 seviyeli kategori ağacı)
-- Sorumlu: Hayrunnisa Sarı | Bağımlılık: BAG-5 (DDL), BAG-2 (Subeler verisi), BAG-30 (veri kararı)
--
-- Tek çalıştırma yöntemi: dosya TRUNCATE ... RESTART IDENTITY CASCADE ile başlar.
-- Bu yüzden yalnızca install.sql sırasıyla (M1 seed -> M2 seed -> M3 seed) çalıştırılmalıdır;
-- tek başına yeniden çalıştırmak Modül 3 verisini (CASCADE) siler.
-- Kaynak/ lisans notu: ayrıntılar data/README.md içinde. Başlık, yazar ve yıllar gerçek eserlerden;
-- ISBN, sayfa sayısı ve yayınevi eşleştirmesi örnek amaçlı üretilmiştir (gerçek değildir).
-- Kopya durumları şimdilik 'Rafta'dır; BAG-10 sahibi ödünçteki kopyaları 'Ödünçte' yapar.
-- Dosya UTF-8 olmalıdır (psql: \\encoding UTF8).
-- =====================================================================

TRUNCATE Kitap_Kopyalari, Raflar, Kitap_Yazar, Kitaplar, Kategoriler, Yayinevleri RESTART IDENTITY CASCADE;\nDELETE FROM Yazarlar;

-- Yayınevleri
INSERT INTO Yayinevleri (yayinevi_adi, sehir) VALUES""")
L.append(",\n".join(f"  ({q(p)}, 'İstanbul')" for p in PUBS)+";\n")
L.append("-- Kategori ağacı: 1. seviye (kök)\nINSERT INTO Kategoriler (ust_kategori_id, kategori_adi) VALUES\n"+",\n".join(f"  (NULL, {q(k)})" for k in TREE)+";\n")
l2=[(u,l) for u,d in TREE.items() for l in d]
L.append("-- 2. seviye\nINSERT INTO Kategoriler (ust_kategori_id, kategori_adi)\nSELECT u.kategori_id, v.ad FROM (VALUES\n"+",\n".join(f"  ({q(u)}, {q(l)})" for u,l in l2)+"\n) AS v(ust, ad) JOIN Kategoriler u ON u.kategori_adi = v.ust AND u.ust_kategori_id IS NULL;\n")
l3=[(l,y) for d in TREE.values() for l,ys in d.items() for y in ys]
L.append("-- 3. seviye (kitaplar bu yaprak kategorilere bağlanır)\nINSERT INTO Kategoriler (ust_kategori_id, kategori_adi)\nSELECT u.kategori_id, v.ad FROM (VALUES\n"+",\n".join(f"  ({q(u)}, {q(y)})" for u,y in l3)+"\n) AS v(ust, ad) JOIN Kategoriler u ON u.kategori_adi = v.ust;\n")
L.append("-- Yazarlar\nINSERT INTO Yazarlar (ad, soyad, dogum_yili, olum_yili, uyruk) VALUES\n"+",\n".join(f"  ({q(a[0])}, {q(a[1])}, {n(a[2])}, {n(a[3])}, {q(a[4])})" for a in A.values())+";\n")
L.append("-- Kitaplar\nINSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi, isbn, basim_yili, baski_no, sayfa_sayisi, dil)\nSELECT y.yayinevi_id, k.kategori_id, v.kitap_adi, v.isbn, v.yil, 1, v.sayfa, 'Türkçe' FROM (VALUES\n"+",\n".join(f"  ({q(r['isbn'])}, {q(r['baslik'])}, {q(r['yayinevi'])}, {q(r['leaf'])}, {r['yil']}, {r['sayfa']})" for r in rows)+"\n) AS v(isbn, kitap_adi, yayinevi, kategori, yil, sayfa)\nJOIN Yayinevleri y ON y.yayinevi_adi = v.yayinevi\nJOIN Kategoriler k ON k.kategori_adi = v.kategori\nORDER BY v.isbn;\n")
ky=[]
for r in rows:
    for j,a in enumerate(r['yazarlar'],1): ky.append(f"  ({q(r['isbn'])}, {q(A[a][0])}, {q(A[a][1])}, {j})")
L.append("-- Kitap_Yazar (çoka çok ilişki; birden fazla yazarlı kitap: Veritabanı Sistemlerinin Temelleri)\nINSERT INTO Kitap_Yazar (kitap_id, yazar_id, yazar_sirasi, katki_turu)\nSELECT k.kitap_id, y.yazar_id, v.sira, 'Yazar' FROM (VALUES\n"+",\n".join(ky)+"\n) AS v(isbn, ad, soyad, sira)\nJOIN Kitaplar k ON k.isbn = v.isbn\nJOIN Yazarlar y ON y.ad = v.ad AND y.soyad = v.soyad;\n")
L.append("""-- Raflar: Modül 1'deki her şubeye 8 raf (Subeler önce M1 seed ile dolmuş olmalı)
INSERT INTO Raflar (sube_id, raf_kodu, bolum_adi, kat, kapasite)
SELECT s.sube_id, 'R-' || lpad(g::text, 2, '0'),
       (ARRAY['Türk Edebiyatı','Dünya Edebiyatı','Bilim Kurgu','Şiir ve Öykü','Bilim','Bilgisayar','Tarih','Felsefe'])[g],
       ((g - 1) / 4) + 1, 120
FROM Subeler s CROSS JOIN generate_series(1, 8) AS g;

-- Kopyalar: ilk 20 kitaptan 3, sonraki 77 kitaptan 2 nüsha (toplam 214); son 3 kitabın nüshası yok
-- (sipariş aşamasında katalog kaydı; BAG-8 'kopyasız kitaplar' sorgusu için anlamlı veri).
-- Aynı kitabın nüshaları farklı şubelere dağıtılır; raf aynı şubeden seçilir (bileşik FK ile uyumlu).
WITH b AS (SELECT kitap_id, row_number() OVER (ORDER BY kitap_id) AS rn FROM Kitaplar),
     s AS (SELECT sube_id, row_number() OVER (ORDER BY sube_id) AS sn FROM Subeler),
     ns AS (SELECT count(*) AS c FROM Subeler),
     r AS (SELECT raf_id, sube_id, row_number() OVER (PARTITION BY sube_id ORDER BY raf_id) AS rn FROM Raflar)
INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, raf_id, barkod, durum, edinme_turu, edinme_tarihi, fiyat)
SELECT b.kitap_id, s.sube_id, r.raf_id,
       'BRK-' || lpad(b.rn::text, 4, '0') || '-' || k,
       'Rafta',
       CASE WHEN (b.rn + k) % 3 = 0 THEN 'Bağış' ELSE 'Satın Alma' END,
       DATE '2018-01-01' + ((b.rn * 53 + k * 17) % 2000)::int,
       (60 + ((b.rn * 31 + k * 7) % 45) * 10)::numeric(8,2)
FROM b CROSS JOIN ns
CROSS JOIN LATERAL generate_series(1, CASE WHEN b.rn <= 20 THEN 3 ELSE 2 END) AS k
JOIN s ON s.sn = ((b.rn + k) % ns.c) + 1
JOIN r ON r.sube_id = s.sube_id AND r.rn = ((b.rn * k) % 8) + 1
WHERE b.rn <= 97;
""")
open(OUT+'/sql/02_modul2/02_seed.sql','w',encoding='utf-8').write("\n".join(L))
with open(OUT+'/data/kitaplar.csv','w',encoding='utf-8',newline='') as f:
    w=csv.writer(f); w.writerow(["isbn","kitap_adi","yazarlar","yayinevi","kategori_yolu","basim_yili","sayfa_sayisi","dil"])
    for r in rows: w.writerow([r['isbn'],r['baslik'],"; ".join(r['yazarlar']),r['yayinevi'],leaf2path[r['leaf']],r['yil'],r['sayfa'],"Türkçe"])
from collections import Counter
c=Counter(r['leaf'] for r in rows); print(sorted(c.items(),key=lambda x:x[1]))
print("yazar",len(A),"kitap",len(rows))
