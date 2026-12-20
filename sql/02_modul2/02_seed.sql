-- =====================================================================
-- BAG-6 | Modül 2 örnek veri (100 kitap, 44 yazar, 10 yayınevi, 3 seviyeli kategori ağacı)
-- Sorumlu: Hayrunnisa Sarı | Bağımlılık: BAG-5 (DDL), BAG-2 (Subeler verisi), BAG-30 (veri kararı)
--
-- Tek çalıştırma yöntemi: dosya TRUNCATE ... RESTART IDENTITY CASCADE ile başlar.
-- Bu yüzden yalnızca install.sql sırasıyla (M1 seed -> M2 seed -> M3 seed) çalıştırılmalıdır;
-- tek başına yeniden çalıştırmak Modül 3 verisini (CASCADE) siler.
-- Kaynak/ lisans notu: ayrıntılar data/README.md içinde. Başlık, yazar ve yıllar gerçek eserlerden;
-- ISBN, sayfa sayısı ve yayınevi eşleştirmesi örnek amaçlı üretilmiştir (gerçek değildir).
-- Kopya durumları şimdilik 'Rafta'dır; BAG-10 sahibi ödünçteki kopyaları 'Ödünçte' yapar.
-- Dosya UTF-8 olmalıdır (psql: \encoding UTF8).
-- =====================================================================

TRUNCATE Kitap_Kopyalari, Raflar, Kitap_Yazar, Kitaplar, Kategoriler, Yayinevleri RESTART IDENTITY CASCADE;
DELETE FROM Yazarlar;

-- Yayınevleri
INSERT INTO Yayinevleri (yayinevi_adi, sehir) VALUES
  ('İş Bankası Kültür Yayınları', 'İstanbul'),
  ('Yapı Kredi Yayınları', 'İstanbul'),
  ('Can Yayınları', 'İstanbul'),
  ('Doğan Kitap', 'İstanbul'),
  ('Everest Yayınları', 'İstanbul'),
  ('İletişim Yayınları', 'İstanbul'),
  ('Remzi Kitabevi', 'İstanbul'),
  ('Alfa Yayınları', 'İstanbul'),
  ('Pegasus Yayınları', 'İstanbul'),
  ('Nobel Akademik Yayıncılık', 'İstanbul');

-- Kategori ağacı: 1. seviye (kök)
INSERT INTO Kategoriler (ust_kategori_id, kategori_adi) VALUES
  (NULL, 'Edebiyat'),
  (NULL, 'Bilim ve Teknoloji'),
  (NULL, 'Sosyal Bilimler');

-- 2. seviye
INSERT INTO Kategoriler (ust_kategori_id, kategori_adi)
SELECT u.kategori_id, v.ad FROM (VALUES
  ('Edebiyat', 'Roman'),
  ('Edebiyat', 'Öykü'),
  ('Edebiyat', 'Şiir'),
  ('Bilim ve Teknoloji', 'Doğa Bilimleri'),
  ('Bilim ve Teknoloji', 'Bilgisayar Bilimleri'),
  ('Sosyal Bilimler', 'Tarih'),
  ('Sosyal Bilimler', 'Felsefe')
) AS v(ust, ad) JOIN Kategoriler u ON u.kategori_adi = v.ust AND u.ust_kategori_id IS NULL;

-- 3. seviye (kitaplar bu yaprak kategorilere bağlanır)
INSERT INTO Kategoriler (ust_kategori_id, kategori_adi)
SELECT u.kategori_id, v.ad FROM (VALUES
  ('Roman', 'Türk Romanı'),
  ('Roman', 'Dünya Romanı'),
  ('Roman', 'Bilim Kurgu'),
  ('Öykü', 'Türk Öyküsü'),
  ('Öykü', 'Dünya Öyküsü'),
  ('Şiir', 'Türk Şiiri'),
  ('Doğa Bilimleri', 'Fizik ve Astronomi'),
  ('Doğa Bilimleri', 'Popüler Bilim'),
  ('Bilgisayar Bilimleri', 'Veritabanı Sistemleri'),
  ('Bilgisayar Bilimleri', 'Algoritmalar'),
  ('Tarih', 'Türk ve Osmanlı Tarihi'),
  ('Tarih', 'Dünya Tarihi'),
  ('Felsefe', 'Modern Felsefe'),
  ('Felsefe', 'Siyaset Felsefesi')
) AS v(ust, ad) JOIN Kategoriler u ON u.kategori_adi = v.ust;

-- Yazarlar
INSERT INTO Yazarlar (ad, soyad, dogum_yili, olum_yili, uyruk) VALUES
  ('Orhan', 'Pamuk', 1952, NULL, 'Türk'),
  ('Yaşar', 'Kemal', 1923, 2015, 'Türk'),
  ('Sabahattin', 'Ali', 1907, 1948, 'Türk'),
  ('Oğuz', 'Atay', 1934, 1977, 'Türk'),
  ('Ahmet Hamdi', 'Tanpınar', 1901, 1962, 'Türk'),
  ('Nazım Hikmet', 'Ran', 1902, 1963, 'Türk'),
  ('Orhan Veli', 'Kanık', 1914, 1950, 'Türk'),
  ('Sait Faik', 'Abasıyanık', 1906, 1954, 'Türk'),
  ('Peyami', 'Safa', 1899, 1961, 'Türk'),
  ('Halide Edib', 'Adıvar', 1884, 1964, 'Türk'),
  ('Reşat Nuri', 'Güntekin', 1889, 1956, 'Türk'),
  ('Elif', 'Şafak', 1971, NULL, 'Türk'),
  ('Latife', 'Tekin', 1957, NULL, 'Türk'),
  ('Orhan', 'Kemal', 1914, 1970, 'Türk'),
  ('Fyodor', 'Dostoyevski', 1821, 1881, 'Rus'),
  ('Lev', 'Tolstoy', 1828, 1910, 'Rus'),
  ('Anton', 'Çehov', 1860, 1904, 'Rus'),
  ('Franz', 'Kafka', 1883, 1924, 'Çek'),
  ('George', 'Orwell', 1903, 1950, 'İngiliz'),
  ('Aldous', 'Huxley', 1894, 1963, 'İngiliz'),
  ('Ray', 'Bradbury', 1920, 2012, 'Amerikalı'),
  ('Isaac', 'Asimov', 1920, 1992, 'Amerikalı'),
  ('Gabriel', 'García Márquez', 1927, 2014, 'Kolombiyalı'),
  ('Albert', 'Camus', 1913, 1960, 'Fransız'),
  ('Jean-Paul', 'Sartre', 1905, 1980, 'Fransız'),
  ('Victor', 'Hugo', 1802, 1885, 'Fransız'),
  ('Jane', 'Austen', 1775, 1817, 'İngiliz'),
  ('Charles', 'Dickens', 1812, 1870, 'İngiliz'),
  ('Stefan', 'Zweig', 1881, 1942, 'Avusturyalı'),
  ('Paulo', 'Coelho', 1947, NULL, 'Brezilyalı'),
  ('Carl', 'Sagan', 1934, 1996, 'Amerikalı'),
  ('Stephen', 'Hawking', 1942, 2018, 'İngiliz'),
  ('Richard', 'Feynman', 1918, 1988, 'Amerikalı'),
  ('Yuval Noah', 'Harari', 1976, NULL, 'İsrailli'),
  ('Friedrich', 'Nietzsche', 1844, 1900, 'Alman'),
  ('Jean-Jacques', 'Rousseau', 1712, 1778, 'Fransız'),
  ('Niccolò', 'Machiavelli', 1469, 1527, 'İtalyan'),
  ('İlber', 'Ortaylı', 1947, NULL, 'Türk'),
  ('Halil', 'İnalcık', 1916, 2016, 'Türk'),
  ('Abraham', 'Silberschatz', 1952, NULL, 'Amerikalı'),
  ('Ramez', 'Elmasri', NULL, NULL, 'Amerikalı'),
  ('Shamkant', 'Navathe', NULL, NULL, 'Amerikalı'),
  ('C. J.', 'Date', 1941, NULL, 'İngiliz'),
  ('Thomas H.', 'Cormen', NULL, NULL, 'Amerikalı'),
  ('Donald', 'Knuth', 1938, NULL, 'Amerikalı');

-- Kitaplar
INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi, isbn, basim_yili, baski_no, sayfa_sayisi, dil)
SELECT y.yayinevi_id, k.kategori_id, v.kitap_adi, v.isbn, v.yil, 1, v.sayfa, 'Türkçe' FROM (VALUES
  ('978-605-100001-5', 'Kara Kitap', 'Doğan Kitap', 'Türk Romanı', 1990, 224),
  ('978-605-100002-2', 'Benim Adım Kırmızı', 'İş Bankası Kültür Yayınları', 'Türk Romanı', 1998, 135),
  ('978-605-100003-9', 'Kar', 'Alfa Yayınları', 'Türk Romanı', 2002, 391),
  ('978-605-100004-6', 'Masumiyet Müzesi', 'Everest Yayınları', 'Türk Romanı', 2008, 360),
  ('978-605-100005-3', 'Cevdet Bey ve Oğulları', 'Yapı Kredi Yayınları', 'Türk Romanı', 1982, 338),
  ('978-605-100006-0', 'İnce Memed', 'Pegasus Yayınları', 'Türk Romanı', 1955, 252),
  ('978-605-100007-7', 'Yer Demir Gök Bakır', 'İletişim Yayınları', 'Türk Romanı', 1963, 214),
  ('978-605-100008-4', 'Ölmez Otu', 'Can Yayınları', 'Türk Romanı', 1968, 668),
  ('978-605-100009-1', 'Kürk Mantolu Madonna', 'Nobel Akademik Yayıncılık', 'Türk Romanı', 1943, 199),
  ('978-605-100010-7', 'İçimizdeki Şeytan', 'Remzi Kitabevi', 'Türk Romanı', 1940, 714),
  ('978-605-100011-4', 'Kuyucaklı Yusuf', 'Doğan Kitap', 'Türk Romanı', 1937, 542),
  ('978-605-100012-1', 'Tutunamayanlar', 'İş Bankası Kültür Yayınları', 'Türk Romanı', 1971, 142),
  ('978-605-100013-8', 'Tehlikeli Oyunlar', 'Alfa Yayınları', 'Türk Romanı', 1973, 140),
  ('978-605-100014-5', 'Bir Bilim Adamının Romanı', 'Everest Yayınları', 'Türk Romanı', 1975, 205),
  ('978-605-100015-2', 'Huzur', 'Yapı Kredi Yayınları', 'Türk Romanı', 1949, 333),
  ('978-605-100016-9', 'Saatleri Ayarlama Enstitüsü', 'Pegasus Yayınları', 'Türk Romanı', 1954, 348),
  ('978-605-100017-6', 'Mahur Beste', 'İletişim Yayınları', 'Türk Romanı', 1975, 627),
  ('978-605-100018-3', 'Dokuzuncu Hariciye Koğuşu', 'Can Yayınları', 'Türk Romanı', 1930, 137),
  ('978-605-100019-0', 'Fatih-Harbiye', 'Nobel Akademik Yayıncılık', 'Türk Romanı', 1931, 684),
  ('978-605-100020-6', 'Sinekli Bakkal', 'Remzi Kitabevi', 'Türk Romanı', 1936, 313),
  ('978-605-100021-3', 'Ateşten Gömlek', 'Doğan Kitap', 'Türk Romanı', 1922, 668),
  ('978-605-100022-0', 'Çalıkuşu', 'İş Bankası Kültür Yayınları', 'Türk Romanı', 1922, 539),
  ('978-605-100023-7', 'Yaprak Dökümü', 'Alfa Yayınları', 'Türk Romanı', 1939, 335),
  ('978-605-100024-4', 'Aşk', 'Everest Yayınları', 'Türk Romanı', 2009, 569),
  ('978-605-100025-1', 'Baba ve Piç', 'Yapı Kredi Yayınları', 'Türk Romanı', 2006, 713),
  ('978-605-100026-8', 'Mahrem', 'Pegasus Yayınları', 'Türk Romanı', 2000, 394),
  ('978-605-100027-5', 'Sevgili Arsız Ölüm', 'İletişim Yayınları', 'Türk Romanı', 1983, 116),
  ('978-605-100028-2', 'Berci Kristin Çöp Masalları', 'Can Yayınları', 'Türk Romanı', 1984, 273),
  ('978-605-100029-9', 'Bereketli Topraklar Üzerinde', 'Nobel Akademik Yayıncılık', 'Türk Romanı', 1954, 542),
  ('978-605-100030-5', 'Murtaza', 'Remzi Kitabevi', 'Türk Romanı', 1952, 458),
  ('978-605-100031-2', 'Suç ve Ceza', 'Doğan Kitap', 'Dünya Romanı', 1866, 394),
  ('978-605-100032-9', 'Karamazov Kardeşler', 'İş Bankası Kültür Yayınları', 'Dünya Romanı', 1880, 269),
  ('978-605-100033-6', 'Budala', 'Alfa Yayınları', 'Dünya Romanı', 1869, 330),
  ('978-605-100034-3', 'Anna Karenina', 'Everest Yayınları', 'Dünya Romanı', 1877, 454),
  ('978-605-100035-0', 'Savaş ve Barış', 'Yapı Kredi Yayınları', 'Dünya Romanı', 1869, 214),
  ('978-605-100036-7', 'Dava', 'Pegasus Yayınları', 'Dünya Romanı', 1925, 204),
  ('978-605-100037-4', 'Dönüşüm', 'İletişim Yayınları', 'Dünya Romanı', 1915, 499),
  ('978-605-100038-1', 'Şato', 'Can Yayınları', 'Dünya Romanı', 1926, 209),
  ('978-605-100039-8', 'Yabancı', 'Nobel Akademik Yayıncılık', 'Dünya Romanı', 1942, 477),
  ('978-605-100040-4', 'Veba', 'Remzi Kitabevi', 'Dünya Romanı', 1947, 462),
  ('978-605-100041-1', 'Bulantı', 'Doğan Kitap', 'Dünya Romanı', 1938, 380),
  ('978-605-100042-8', 'Yüzyıllık Yalnızlık', 'İş Bankası Kültür Yayınları', 'Dünya Romanı', 1967, 154),
  ('978-605-100043-5', 'Kolera Günlerinde Aşk', 'Alfa Yayınları', 'Dünya Romanı', 1985, 580),
  ('978-605-100044-2', 'Sefiller', 'Everest Yayınları', 'Dünya Romanı', 1862, 659),
  ('978-605-100045-9', 'Notre Dame''ın Kamburu', 'Yapı Kredi Yayınları', 'Dünya Romanı', 1831, 237),
  ('978-605-100046-6', 'Gurur ve Önyargı', 'Pegasus Yayınları', 'Dünya Romanı', 1813, 497),
  ('978-605-100047-3', 'Büyük Umutlar', 'İletişim Yayınları', 'Dünya Romanı', 1861, 190),
  ('978-605-100048-0', 'Oliver Twist', 'Can Yayınları', 'Dünya Romanı', 1838, 675),
  ('978-605-100049-7', 'Bir Kadının Hayatından Yirmi Dört Saat', 'Nobel Akademik Yayıncılık', 'Dünya Romanı', 1927, 410),
  ('978-605-100050-3', 'Satranç', 'Remzi Kitabevi', 'Dünya Romanı', 1942, 480),
  ('978-605-100051-0', 'Simyacı', 'Doğan Kitap', 'Dünya Romanı', 1988, 701),
  ('978-605-100052-7', 'Hayvan Çiftliği', 'İş Bankası Kültür Yayınları', 'Dünya Romanı', 1945, 306),
  ('978-605-100053-4', 'Semaver', 'Alfa Yayınları', 'Türk Öyküsü', 1936, 181),
  ('978-605-100054-1', 'Lüzumsuz Adam', 'Everest Yayınları', 'Türk Öyküsü', 1948, 156),
  ('978-605-100055-8', 'Alemdağ''da Var Bir Yılan', 'Yapı Kredi Yayınları', 'Türk Öyküsü', 1954, 343),
  ('978-605-100056-5', '6 Numaralı Koğuş', 'Pegasus Yayınları', 'Dünya Öyküsü', 1892, 406),
  ('978-605-100057-2', 'Bir Memurun Ölümü ve Diğer Öyküler', 'İletişim Yayınları', 'Dünya Öyküsü', 1883, 191),
  ('978-605-100058-9', 'Amok Koşucusu', 'Can Yayınları', 'Dünya Öyküsü', 1922, 348),
  ('978-605-100059-6', 'Memleketimden İnsan Manzaraları', 'Nobel Akademik Yayıncılık', 'Türk Şiiri', 1966, 213),
  ('978-605-100060-2', 'Kuvâyi Milliye', 'Remzi Kitabevi', 'Türk Şiiri', 1968, 499),
  ('978-605-100061-9', 'Garip', 'Doğan Kitap', 'Türk Şiiri', 1941, 394),
  ('978-605-100062-6', 'Vazgeçemediğim', 'İş Bankası Kültür Yayınları', 'Türk Şiiri', 1945, 574),
  ('978-605-100063-3', 'Zamanın Kısa Tarihi', 'Alfa Yayınları', 'Fizik ve Astronomi', 1988, 483),
  ('978-605-100064-0', 'Kara Delikler ve Bebek Evrenler', 'Everest Yayınları', 'Fizik ve Astronomi', 1993, 276),
  ('978-605-100065-7', 'Kozmos', 'Yapı Kredi Yayınları', 'Fizik ve Astronomi', 1980, 489),
  ('978-605-100066-4', 'Soluk Mavi Nokta', 'Pegasus Yayınları', 'Fizik ve Astronomi', 1994, 473),
  ('978-605-100067-1', 'Elbette Eğleniyorsunuz Bay Feynman!', 'İletişim Yayınları', 'Fizik ve Astronomi', 1985, 324),
  ('978-605-100068-8', 'Altı Kolay Parça', 'Can Yayınları', 'Fizik ve Astronomi', 1994, 383),
  ('978-605-100069-5', 'Sapiens', 'Nobel Akademik Yayıncılık', 'Popüler Bilim', 2011, 183),
  ('978-605-100070-1', 'Homo Deus', 'Remzi Kitabevi', 'Popüler Bilim', 2015, 285),
  ('978-605-100071-8', '21. Yüzyıl İçin 21 Ders', 'Doğan Kitap', 'Popüler Bilim', 2018, 656),
  ('978-605-100072-5', 'Cennetin Ejderhaları', 'İş Bankası Kültür Yayınları', 'Popüler Bilim', 1977, 360),
  ('978-605-100073-2', 'Veritabanı Sistemleri Kavramları', 'Alfa Yayınları', 'Veritabanı Sistemleri', 2019, 277),
  ('978-605-100074-9', 'Veritabanı Sistemlerinin Temelleri', 'Everest Yayınları', 'Veritabanı Sistemleri', 2015, 583),
  ('978-605-100075-6', 'Veritabanı Sistemlerine Giriş', 'Yapı Kredi Yayınları', 'Veritabanı Sistemleri', 2003, 498),
  ('978-605-100076-3', 'Algoritmalara Giriş', 'Pegasus Yayınları', 'Algoritmalar', 2009, 386),
  ('978-605-100077-0', 'Bilgisayar Programlama Sanatı', 'İletişim Yayınları', 'Algoritmalar', 1968, 680),
  ('978-605-100078-7', 'İmparatorluğun En Uzun Yüzyılı', 'Can Yayınları', 'Türk ve Osmanlı Tarihi', 1983, 334),
  ('978-605-100079-4', 'Osmanlı''yı Yeniden Keşfetmek', 'Nobel Akademik Yayıncılık', 'Türk ve Osmanlı Tarihi', 2006, 442),
  ('978-605-100080-0', 'Gelenekten Geleceğe', 'Remzi Kitabevi', 'Türk ve Osmanlı Tarihi', 2000, 167),
  ('978-605-100081-7', 'Osmanlı İmparatorluğu: Klasik Çağ', 'Doğan Kitap', 'Türk ve Osmanlı Tarihi', 1973, 344),
  ('978-605-100082-4', 'Devlet-i Aliyye', 'İş Bankası Kültür Yayınları', 'Türk ve Osmanlı Tarihi', 2009, 142),
  ('978-605-100083-1', 'İnsanlığın Yıldızlaştığı Anlar', 'Alfa Yayınları', 'Dünya Tarihi', 1927, 433),
  ('978-605-100084-8', 'Magellan', 'Everest Yayınları', 'Dünya Tarihi', 1938, 520),
  ('978-605-100085-5', 'Böyle Buyurdu Zerdüşt', 'Yapı Kredi Yayınları', 'Modern Felsefe', 1883, 384),
  ('978-605-100086-2', 'Ahlakın Soykütüğü', 'Pegasus Yayınları', 'Modern Felsefe', 1887, 177),
  ('978-605-100087-9', 'Varoluşçuluk', 'İletişim Yayınları', 'Modern Felsefe', 1946, 326),
  ('978-605-100088-6', 'Sisyphos Söyleni', 'Can Yayınları', 'Modern Felsefe', 1942, 690),
  ('978-605-100089-3', 'Prens', 'Nobel Akademik Yayıncılık', 'Siyaset Felsefesi', 1532, 432),
  ('978-605-100090-9', 'Toplum Sözleşmesi', 'Remzi Kitabevi', 'Siyaset Felsefesi', 1762, 327),
  ('978-605-100091-6', 'İnsanlar Arasındaki Eşitsizliğin Kaynağı', 'Doğan Kitap', 'Siyaset Felsefesi', 1755, 621),
  ('978-605-100092-3', '1984', 'İş Bankası Kültür Yayınları', 'Bilim Kurgu', 1949, 515),
  ('978-605-100093-0', 'Cesur Yeni Dünya', 'Alfa Yayınları', 'Bilim Kurgu', 1932, 579),
  ('978-605-100094-7', 'Fahrenheit 451', 'Everest Yayınları', 'Bilim Kurgu', 1953, 256),
  ('978-605-100095-4', 'Marslı Günlükleri', 'Yapı Kredi Yayınları', 'Bilim Kurgu', 1950, 381),
  ('978-605-100096-1', 'Ben, Robot', 'Pegasus Yayınları', 'Bilim Kurgu', 1950, 252),
  ('978-605-100097-8', 'Çelik Mağaralar', 'İletişim Yayınları', 'Bilim Kurgu', 1954, 362),
  ('978-605-100098-5', 'Vakıf', 'Can Yayınları', 'Bilim Kurgu', 1951, 684),
  ('978-605-100099-2', 'Vakıf ve İmparatorluk', 'Nobel Akademik Yayıncılık', 'Bilim Kurgu', 1952, 661),
  ('978-605-100100-5', 'İkinci Vakıf', 'Remzi Kitabevi', 'Bilim Kurgu', 1953, 379)
) AS v(isbn, kitap_adi, yayinevi, kategori, yil, sayfa)
JOIN Yayinevleri y ON y.yayinevi_adi = v.yayinevi
JOIN Kategoriler k ON k.kategori_adi = v.kategori
ORDER BY v.isbn;

-- Kitap_Yazar (çoka çok ilişki; birden fazla yazarlı kitap: Veritabanı Sistemlerinin Temelleri)
INSERT INTO Kitap_Yazar (kitap_id, yazar_id, yazar_sirasi, katki_turu)
SELECT k.kitap_id, y.yazar_id, v.sira, 'Yazar' FROM (VALUES
  ('978-605-100001-5', 'Orhan', 'Pamuk', 1),
  ('978-605-100002-2', 'Orhan', 'Pamuk', 1),
  ('978-605-100003-9', 'Orhan', 'Pamuk', 1),
  ('978-605-100004-6', 'Orhan', 'Pamuk', 1),
  ('978-605-100005-3', 'Orhan', 'Pamuk', 1),
  ('978-605-100006-0', 'Yaşar', 'Kemal', 1),
  ('978-605-100007-7', 'Yaşar', 'Kemal', 1),
  ('978-605-100008-4', 'Yaşar', 'Kemal', 1),
  ('978-605-100009-1', 'Sabahattin', 'Ali', 1),
  ('978-605-100010-7', 'Sabahattin', 'Ali', 1),
  ('978-605-100011-4', 'Sabahattin', 'Ali', 1),
  ('978-605-100012-1', 'Oğuz', 'Atay', 1),
  ('978-605-100013-8', 'Oğuz', 'Atay', 1),
  ('978-605-100014-5', 'Oğuz', 'Atay', 1),
  ('978-605-100015-2', 'Ahmet Hamdi', 'Tanpınar', 1),
  ('978-605-100016-9', 'Ahmet Hamdi', 'Tanpınar', 1),
  ('978-605-100017-6', 'Ahmet Hamdi', 'Tanpınar', 1),
  ('978-605-100018-3', 'Peyami', 'Safa', 1),
  ('978-605-100019-0', 'Peyami', 'Safa', 1),
  ('978-605-100020-6', 'Halide Edib', 'Adıvar', 1),
  ('978-605-100021-3', 'Halide Edib', 'Adıvar', 1),
  ('978-605-100022-0', 'Reşat Nuri', 'Güntekin', 1),
  ('978-605-100023-7', 'Reşat Nuri', 'Güntekin', 1),
  ('978-605-100024-4', 'Elif', 'Şafak', 1),
  ('978-605-100025-1', 'Elif', 'Şafak', 1),
  ('978-605-100026-8', 'Elif', 'Şafak', 1),
  ('978-605-100027-5', 'Latife', 'Tekin', 1),
  ('978-605-100028-2', 'Latife', 'Tekin', 1),
  ('978-605-100029-9', 'Orhan', 'Kemal', 1),
  ('978-605-100030-5', 'Orhan', 'Kemal', 1),
  ('978-605-100031-2', 'Fyodor', 'Dostoyevski', 1),
  ('978-605-100032-9', 'Fyodor', 'Dostoyevski', 1),
  ('978-605-100033-6', 'Fyodor', 'Dostoyevski', 1),
  ('978-605-100034-3', 'Lev', 'Tolstoy', 1),
  ('978-605-100035-0', 'Lev', 'Tolstoy', 1),
  ('978-605-100036-7', 'Franz', 'Kafka', 1),
  ('978-605-100037-4', 'Franz', 'Kafka', 1),
  ('978-605-100038-1', 'Franz', 'Kafka', 1),
  ('978-605-100039-8', 'Albert', 'Camus', 1),
  ('978-605-100040-4', 'Albert', 'Camus', 1),
  ('978-605-100041-1', 'Jean-Paul', 'Sartre', 1),
  ('978-605-100042-8', 'Gabriel', 'García Márquez', 1),
  ('978-605-100043-5', 'Gabriel', 'García Márquez', 1),
  ('978-605-100044-2', 'Victor', 'Hugo', 1),
  ('978-605-100045-9', 'Victor', 'Hugo', 1),
  ('978-605-100046-6', 'Jane', 'Austen', 1),
  ('978-605-100047-3', 'Charles', 'Dickens', 1),
  ('978-605-100048-0', 'Charles', 'Dickens', 1),
  ('978-605-100049-7', 'Stefan', 'Zweig', 1),
  ('978-605-100050-3', 'Stefan', 'Zweig', 1),
  ('978-605-100051-0', 'Paulo', 'Coelho', 1),
  ('978-605-100052-7', 'George', 'Orwell', 1),
  ('978-605-100053-4', 'Sait Faik', 'Abasıyanık', 1),
  ('978-605-100054-1', 'Sait Faik', 'Abasıyanık', 1),
  ('978-605-100055-8', 'Sait Faik', 'Abasıyanık', 1),
  ('978-605-100056-5', 'Anton', 'Çehov', 1),
  ('978-605-100057-2', 'Anton', 'Çehov', 1),
  ('978-605-100058-9', 'Stefan', 'Zweig', 1),
  ('978-605-100059-6', 'Nazım Hikmet', 'Ran', 1),
  ('978-605-100060-2', 'Nazım Hikmet', 'Ran', 1),
  ('978-605-100061-9', 'Orhan Veli', 'Kanık', 1),
  ('978-605-100062-6', 'Orhan Veli', 'Kanık', 1),
  ('978-605-100063-3', 'Stephen', 'Hawking', 1),
  ('978-605-100064-0', 'Stephen', 'Hawking', 1),
  ('978-605-100065-7', 'Carl', 'Sagan', 1),
  ('978-605-100066-4', 'Carl', 'Sagan', 1),
  ('978-605-100067-1', 'Richard', 'Feynman', 1),
  ('978-605-100068-8', 'Richard', 'Feynman', 1),
  ('978-605-100069-5', 'Yuval Noah', 'Harari', 1),
  ('978-605-100070-1', 'Yuval Noah', 'Harari', 1),
  ('978-605-100071-8', 'Yuval Noah', 'Harari', 1),
  ('978-605-100072-5', 'Carl', 'Sagan', 1),
  ('978-605-100073-2', 'Abraham', 'Silberschatz', 1),
  ('978-605-100074-9', 'Ramez', 'Elmasri', 1),
  ('978-605-100074-9', 'Shamkant', 'Navathe', 2),
  ('978-605-100075-6', 'C. J.', 'Date', 1),
  ('978-605-100076-3', 'Thomas H.', 'Cormen', 1),
  ('978-605-100077-0', 'Donald', 'Knuth', 1),
  ('978-605-100078-7', 'İlber', 'Ortaylı', 1),
  ('978-605-100079-4', 'İlber', 'Ortaylı', 1),
  ('978-605-100080-0', 'İlber', 'Ortaylı', 1),
  ('978-605-100081-7', 'Halil', 'İnalcık', 1),
  ('978-605-100082-4', 'Halil', 'İnalcık', 1),
  ('978-605-100083-1', 'Stefan', 'Zweig', 1),
  ('978-605-100084-8', 'Stefan', 'Zweig', 1),
  ('978-605-100085-5', 'Friedrich', 'Nietzsche', 1),
  ('978-605-100086-2', 'Friedrich', 'Nietzsche', 1),
  ('978-605-100087-9', 'Jean-Paul', 'Sartre', 1),
  ('978-605-100088-6', 'Albert', 'Camus', 1),
  ('978-605-100089-3', 'Niccolò', 'Machiavelli', 1),
  ('978-605-100090-9', 'Jean-Jacques', 'Rousseau', 1),
  ('978-605-100091-6', 'Jean-Jacques', 'Rousseau', 1),
  ('978-605-100092-3', 'George', 'Orwell', 1),
  ('978-605-100093-0', 'Aldous', 'Huxley', 1),
  ('978-605-100094-7', 'Ray', 'Bradbury', 1),
  ('978-605-100095-4', 'Ray', 'Bradbury', 1),
  ('978-605-100096-1', 'Isaac', 'Asimov', 1),
  ('978-605-100097-8', 'Isaac', 'Asimov', 1),
  ('978-605-100098-5', 'Isaac', 'Asimov', 1),
  ('978-605-100099-2', 'Isaac', 'Asimov', 1),
  ('978-605-100100-5', 'Isaac', 'Asimov', 1)
) AS v(isbn, ad, soyad, sira)
JOIN Kitaplar k ON k.isbn = v.isbn
JOIN Yazarlar y ON y.ad = v.ad AND y.soyad = v.soyad;

-- Raflar: Modül 1'deki her şubeye 8 raf (Subeler önce M1 seed ile dolmuş olmalı)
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
