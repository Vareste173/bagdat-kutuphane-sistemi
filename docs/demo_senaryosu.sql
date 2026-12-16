-- =====================================================================
-- BAĞDAT demo senaryosu (ORTAK DOSYA)
-- Çalıştırma (depo kökünden, temiz kurulumdan sonra):  psql -d bagdat_test -f docs/demo_senaryosu.sql
-- Her adım sahibi kendi bölümünü "-- ===== ... =====" başlığıyla sona ekler.
-- Her adımın altında "Beklenen çıktı" yorumu vardır.
-- Tüm adımlar aynı demo üyesini kullanır: demo@ornek.invalid (Öğrenci: 15 gün ödünç, 3 uzatma, günlük ceza 1,50 TL).
-- Not: dosya veri bırakır; ikinci kez çalıştırmak için önce bash tests/run_all.sh ile temiz kurulum yapın.
-- =====================================================================

-- ===== Üyelik ve katalog adımları (Adım 1-2) [BAG-29] =====

-- ---------------------------------------------------------------------
-- Adım 1a: yeni üye kaydı
-- ---------------------------------------------------------------------
\echo '== Adım 1a: yeni üye kaydı (öğrenci üyelik tipi)'
INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
SELECT uyelik_tipi_id, 'Demo', 'Uye', 'demo@ornek.invalid', 'demo-sifre-hash'
  FROM Uyelik_Tipleri WHERE tip_adi = 'Öğrenci';

SELECT u.uye_id, u.ad, u.soyad, u.eposta, t.tip_adi, t.max_kitap_hakki, t.max_odunc_gun
  FROM Uyeler u JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
 WHERE u.eposta = 'demo@ornek.invalid';
-- Beklenen çıktı: 1 satır; ad 'Demo', soyad 'Uye', eposta 'demo@ornek.invalid', tip_adi 'Öğrenci'
--                 (max_kitap_hakki ve max_odunc_gun üyelik tipi kurallarından gelir).

-- ---------------------------------------------------------------------
-- Adım 1b: aktif kütüphane kartı
-- ---------------------------------------------------------------------
\echo '== Adım 1b: üyeye aktif kütüphane kartı verilir'
INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi, gecerlilik_bitis)
SELECT uye_id, 'DEMO-KART-1', CURRENT_DATE, CURRENT_DATE + 365
  FROM Uyeler WHERE eposta = 'demo@ornek.invalid';

SELECT u.eposta, k.barkod_no, k.durum, k.verilme_tarihi, k.gecerlilik_bitis
  FROM Kutuphane_Kartlari k JOIN Uyeler u ON u.uye_id = k.uye_id
 WHERE u.eposta = 'demo@ornek.invalid';
-- Beklenen çıktı: 1 satır; barkod_no 'DEMO-KART-1', durum 'Aktif', verilme_tarihi bugün, gecerlilik_bitis bugün + 365 gün.

\echo '== Adım 1c: aynı üyeye ikinci aktif kart verilemez'
DO $$
BEGIN
    INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi, gecerlilik_bitis)
    SELECT uye_id, 'DEMO-KART-2', CURRENT_DATE, CURRENT_DATE + 365
      FROM Uyeler WHERE eposta = 'demo@ornek.invalid';
EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE 'ENGEL (beklenen): %', SQLERRM;
END $$;
-- Beklenen çıktı: NOTICE:  ENGEL (beklenen): duplicate key value violates unique constraint "ux_kart_tek_aktif"

-- ---------------------------------------------------------------------
-- Adım 2: kitap arama (v_kitap_arama)
-- ---------------------------------------------------------------------
\echo '== Adım 2a: arama için demo kitabı ve 3 nüsha (2 rafta, 1 ödünçte) hazırlanır'
INSERT INTO Subeler (sube_adi) VALUES ('DEMO_ARAMA_SUBE');
INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('DEMO_ARAMA_YAYINEVI');
INSERT INTO Kategoriler (kategori_adi) VALUES ('DEMO_ARAMA_KATEGORI');
INSERT INTO Yazarlar (ad, soyad) VALUES ('Demo', 'Yazar');
INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi)
SELECT y.yayinevi_id, k.kategori_id, 'DEMO_ARAMA_KITABI'
  FROM Yayinevleri y, Kategoriler k
 WHERE y.yayinevi_adi = 'DEMO_ARAMA_YAYINEVI' AND k.kategori_adi = 'DEMO_ARAMA_KATEGORI';
INSERT INTO Kitap_Yazar (kitap_id, yazar_id)
SELECT kt.kitap_id, ya.yazar_id
  FROM Kitaplar kt, Yazarlar ya
 WHERE kt.kitap_adi = 'DEMO_ARAMA_KITABI' AND ya.ad = 'Demo' AND ya.soyad = 'Yazar';
INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum)
SELECT kt.kitap_id, s.sube_id, b.barkod, b.durum
  FROM Kitaplar kt, Subeler s,
       (VALUES ('DEMO-A1', 'Rafta'), ('DEMO-A2', 'Rafta'), ('DEMO-A3', 'Ödünçte')) AS b(barkod, durum)
 WHERE kt.kitap_adi = 'DEMO_ARAMA_KITABI' AND s.sube_adi = 'DEMO_ARAMA_SUBE';

\echo '== Adım 2b: kitap adıyla arama: yazar ve mevcut kopya sayısı'
SELECT kitap_adi, yazarlar, kategori_adi, sube_adi, mevcut_kopya_sayisi
  FROM v_kitap_arama
 WHERE kitap_adi ILIKE '%arama_kitabi%';
-- Beklenen çıktı: 1 satır; kitap_adi 'DEMO_ARAMA_KITABI', yazarlar 'Demo Yazar', kategori_adi 'DEMO_ARAMA_KATEGORI',
--                 sube_adi 'DEMO_ARAMA_SUBE', mevcut_kopya_sayisi 2 (ödünçteki nüsha sayılmaz).

-- ===== Dolaşım adımları (Adım 3-4) [BAG-29] =====

\echo '== Hazırlık: dolaşım için şube, kitap ve 3 nüsha (üye: Adım 1 demo üyesi)'
INSERT INTO Subeler (sube_adi) VALUES ('DEMO_SUBE');
INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('DEMO_YAYINEVI');
INSERT INTO Kategoriler (kategori_adi) VALUES ('DEMO_KATEGORI');
INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi)
SELECT y.yayinevi_id, k.kategori_id, 'DEMO_KITAP'
  FROM Yayinevleri y, Kategoriler k
 WHERE y.yayinevi_adi = 'DEMO_YAYINEVI' AND k.kategori_adi = 'DEMO_KATEGORI';
INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum)
SELECT kt.kitap_id, s.sube_id, b.barkod, 'Rafta'
  FROM Kitaplar kt, Subeler s, (VALUES ('DEMO-D1'), ('DEMO-D2'), ('DEMO-D3')) AS b(barkod)
 WHERE kt.kitap_adi = 'DEMO_KITAP' AND s.sube_adi = 'DEMO_SUBE';

SELECT uye_id      AS uye      FROM Uyeler          WHERE eposta = 'demo@ornek.invalid' \gset
SELECT personel_id AS personel FROM Personel        ORDER BY personel_id LIMIT 1 \gset
SELECT kopya_id    AS kopya1   FROM Kitap_Kopyalari WHERE barkod = 'DEMO-D1' \gset
SELECT kopya_id    AS kopya2   FROM Kitap_Kopyalari WHERE barkod = 'DEMO-D2' \gset
SELECT kopya_id    AS kopya3   FROM Kitap_Kopyalari WHERE barkod = 'DEMO-D3' \gset

-- ---------------------------------------------------------------------
-- Adım 3a: ödünç verme (sp_odunc_ver)
-- ---------------------------------------------------------------------
\echo '== Adım 3a: sp_odunc_ver ile DEMO-D1 nüshası ödünç verilir'
SELECT sp_odunc_ver(:uye, :kopya1, :personel) AS odunc1 \gset
SELECT o.odunc_id, kk.barkod, o.odunc_tarihi, o.son_teslim_tarihi, o.durum, kk.durum AS nusha_durumu
  FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
 WHERE o.odunc_id = :odunc1;
-- Beklenen çıktı: 1 satır; barkod DEMO-D1, odunc_tarihi bugün, son_teslim_tarihi bugün + 15 gün,
--                 durum 'Aktif', nusha_durumu 'Ödünçte'.

-- ---------------------------------------------------------------------
-- Adım 3b: süre uzatma (sp_sure_uzat)
-- ---------------------------------------------------------------------
\echo '== Adım 3b: sp_sure_uzat ile süre uzatılır'
SELECT sp_sure_uzat(:odunc1, :personel) AS yeni_son_teslim;
-- Beklenen çıktı: yeni_son_teslim = bugün + 30 gün (15 + Öğrenci üyelik tipinin 15 günlük uzatması).

SELECT o.son_teslim_tarihi, o.uzatma_sayisi, u.eski_son_tarih, u.yeni_son_tarih
  FROM Odunc_Islemleri o JOIN Odunc_Uzatmalar u ON u.odunc_id = o.odunc_id
 WHERE o.odunc_id = :odunc1;
-- Beklenen çıktı: 1 satır; uzatma_sayisi 1, eski_son_tarih bugün + 15, yeni_son_tarih = son_teslim_tarihi = bugün + 30.

\echo '== Adım 3c: Öğrenci tipinin 3 uzatma hakkı var; kalan 2 hak kullanılır'
SELECT sp_sure_uzat(:odunc1, :personel) AS ikinci_uzatma;
SELECT sp_sure_uzat(:odunc1, :personel) AS ucuncu_uzatma;
-- Beklenen çıktı: ikinci_uzatma = bugün + 45 gün, ucuncu_uzatma = bugün + 60 gün.

\echo '== Adım 3d: dördüncü uzatma denemesi reddedilir'
DO $$
BEGIN
    PERFORM sp_sure_uzat(
        (SELECT o.odunc_id FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
          WHERE kk.barkod = 'DEMO-D1' AND o.teslim_edildigi_tarih IS NULL), NULL);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'ENGEL (beklenen): %', SQLERRM;
END $$;
-- Beklenen çıktı: NOTICE:  ENGEL (beklenen): Uzatma hakkı dolu (3 / 3)

-- ---------------------------------------------------------------------
-- Adım 4a: gecikmiş ödünç (demo için tarihler 20 gün geriye alınır)
-- ---------------------------------------------------------------------
\echo '== Adım 4a: ikinci nüsha ödünç verilir ve 5 gün gecikmiş hale getirilir'
SELECT sp_odunc_ver(:uye, :kopya2, :personel) AS odunc2 \gset
UPDATE Odunc_Islemleri
   SET odunc_tarihi = CURRENT_DATE - 20, son_teslim_tarihi = CURRENT_DATE - 5
 WHERE odunc_id = :odunc2;
SELECT odunc_id, barkod, son_teslim_tarihi, gecikme_gun FROM v_geciken_kitaplar WHERE odunc_id = :odunc2;
-- Beklenen çıktı: 1 satır; barkod DEMO-D2, son_teslim_tarihi bugün - 5 gün, gecikme_gun 5.

-- ---------------------------------------------------------------------
-- Adım 4b: gecikmiş iade ve gecikme cezası (sp_iade_al)
-- ---------------------------------------------------------------------
\echo '== Adım 4b: sp_iade_al ile gecikmiş iade alınır, gecikme cezası oluşur'
SELECT sp_iade_al(:odunc2, :personel) AS ceza1 \gset
SELECT c.ceza_id, c.ceza_turu, c.gecikme_gun, c.toplam_tutar, c.odeme_durumu, kk.durum AS nusha_durumu
  FROM Cezalar c
  JOIN Odunc_Islemleri o ON o.odunc_id = c.odunc_id
  JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
 WHERE c.ceza_id = :ceza1;
-- Beklenen çıktı: 1 satır; ceza_turu 'Gecikme', gecikme_gun 5, toplam_tutar 7.50 (5 gün x 1,50),
--                 odeme_durumu 'Ödenmedi', nusha_durumu 'Rafta'.

\echo '== Adım 4c: cezası ödenmemiş üyeye yeni ödünç verilmez'
DO $$
BEGIN
    PERFORM sp_odunc_ver(
        (SELECT uye_id FROM Uyeler WHERE eposta = 'demo@ornek.invalid'),
        (SELECT kopya_id FROM Kitap_Kopyalari WHERE barkod = 'DEMO-D3'),
        (SELECT personel_id FROM Personel ORDER BY personel_id LIMIT 1));
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'ENGEL (beklenen): %', SQLERRM;
END $$;
-- Beklenen çıktı: NOTICE:  ENGEL (beklenen): Üyenin ödenmemiş cezası var; yeni ödünç verilemez

-- ---------------------------------------------------------------------
-- Adım 4d: ceza ödeme (yordam yok: ödeme kaydı eklenir, ceza durumu güncellenir)
-- ---------------------------------------------------------------------
\echo '== Adım 4d: ceza nakit ödenir'
INSERT INTO Ceza_Odemeleri (ceza_id, personel_id, tutar, odeme_yontemi, makbuz_no)
VALUES (:ceza1, :personel, 7.50, 'Nakit', 'DEMO-MAKBUZ-1');
UPDATE Cezalar SET odeme_durumu = 'Ödendi' WHERE ceza_id = :ceza1;
SELECT c.ceza_id, c.toplam_tutar, c.odeme_durumu, od.tutar AS odenen, od.odeme_yontemi, od.makbuz_no
  FROM Cezalar c JOIN Ceza_Odemeleri od ON od.ceza_id = c.ceza_id
 WHERE c.ceza_id = :ceza1;
-- Beklenen çıktı: 1 satır; toplam_tutar 7.50, odeme_durumu 'Ödendi', odenen 7.50, 'Nakit', 'DEMO-MAKBUZ-1'.

\echo '== Adım 4e: ceza ödendikten sonra üye yeniden ödünç alabilir'
SELECT sp_odunc_ver(:uye, :kopya3, :personel) AS odunc3 \gset
SELECT kk.barkod, o.durum, o.son_teslim_tarihi, o.uzatma_sayisi
  FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
 WHERE o.uye_id = :uye
 ORDER BY kk.barkod;
-- Beklenen çıktı: 3 satır; DEMO-D1 'Aktif' (uzatma_sayisi 3, bugün + 60),
--                 DEMO-D2 'İade Edildi', DEMO-D3 'Aktif' (bugün + 15).

-- ===== Alan ve etkinlik adımları (Adım 5-6) [BAG-29] =====

-- ---------------------------------------------------------------------
-- Adım 5: masa rezervasyonu ve çakışma
-- ---------------------------------------------------------------------
\echo '== Hazırlık: DEMO_SUBE şubesinde bir çalışma salonu ve bir masa'
INSERT INTO Calisma_Salonlari (sube_id, salon_adi, kapasite)
SELECT sube_id, 'DEMO_SALON', 10 FROM Subeler WHERE sube_adi = 'DEMO_SUBE';
INSERT INTO Masalar (salon_id, masa_numarasi, koltuk_sayisi, priz_var_mi)
SELECT salon_id, 'DEMO-M1', 4, TRUE FROM Calisma_Salonlari WHERE salon_adi = 'DEMO_SALON';
SELECT masa_id AS masa FROM Masalar WHERE masa_numarasi = 'DEMO-M1' \gset

\echo '== Adım 5a: demo üye masayı bugün 09:00-11:00 için ayırtır (sp_masa_rezervasyon_olustur)'
SELECT sp_masa_rezervasyon_olustur(:uye, :masa, CURRENT_DATE + TIME '09:00', CURRENT_DATE + TIME '11:00') AS rezervasyon1 \gset
SELECT r.rezervasyon_id, m.masa_numarasi, r.baslangic_saati, r.bitis_saati, r.durum
  FROM Masa_Rezervasyonlari r JOIN Masalar m ON m.masa_id = r.masa_id
 WHERE r.rezervasyon_id = :rezervasyon1;
-- Beklenen çıktı: 1 satır; masa_numarasi 'DEMO-M1', baslangic_saati bugün 09:00, bitis_saati bugün 11:00, durum 'Aktif'.

\echo '== Adım 5b: ikinci bir üye aynı masayı çakışan saatlere ister, engellenir'
INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
SELECT uyelik_tipi_id, 'Demo', 'Misafir', 'demo2@ornek.invalid', 'demo-sifre-hash'
  FROM Uyelik_Tipleri WHERE tip_adi = 'Öğrenci';
DO $$
BEGIN
    PERFORM sp_masa_rezervasyon_olustur(
        (SELECT uye_id FROM Uyeler WHERE eposta = 'demo2@ornek.invalid'),
        (SELECT masa_id FROM Masalar WHERE masa_numarasi = 'DEMO-M1'),
        CURRENT_DATE + TIME '10:00', CURRENT_DATE + TIME '12:00');
EXCEPTION WHEN exclusion_violation THEN
    RAISE NOTICE 'ENGEL (beklenen): %', SQLERRM;
END $$;
-- Beklenen çıktı: NOTICE:  ENGEL (beklenen): conflicting key value violates exclusion constraint "ex_masa_rezervasyon_cakismaz"

\echo '== Adım 5c: demo üye masaya girer ve çalışmayı tamamlar'
UPDATE Masa_Rezervasyonlari SET durum = 'Tamamlandı', giris_zamani = baslangic_saati
 WHERE rezervasyon_id = :rezervasyon1;
SELECT rezervasyon_id, durum, giris_zamani FROM Masa_Rezervasyonlari WHERE rezervasyon_id = :rezervasyon1;
-- Beklenen çıktı: 1 satır; durum 'Tamamlandı', giris_zamani bugün 09:00.

-- ---------------------------------------------------------------------
-- Adım 6: etkinlik kaydı, ay sonu istatistik ve ödül
-- ---------------------------------------------------------------------
\echo '== Adım 6a: personel bir etkinlik açar, demo üye kaydolur (sp_etkinlik_kayit_ol)'
INSERT INTO Etkinlikler (sube_id, salon_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani, kontenjan)
SELECT c.sube_id, c.salon_id, :personel, 'DEMO_ETKINLIK', CURRENT_DATE + TIME '14:00', CURRENT_DATE + TIME '15:00', 5
  FROM Calisma_Salonlari c WHERE c.salon_adi = 'DEMO_SALON';
SELECT etkinlik_id AS etkinlik FROM Etkinlikler WHERE baslik = 'DEMO_ETKINLIK' \gset
SELECT sp_etkinlik_kayit_ol(:etkinlik, :uye) AS kayit;
SELECT e.baslik, u.eposta, k.durum, k.katildi_mi
  FROM Etkinlik_Katilimcilari k
  JOIN Etkinlikler e ON e.etkinlik_id = k.etkinlik_id
  JOIN Uyeler u ON u.uye_id = k.uye_id
 WHERE k.etkinlik_id = :etkinlik;
-- Beklenen çıktı: 1 satır; baslik 'DEMO_ETKINLIK', eposta 'demo@ornek.invalid', durum 'Kayıtlı', katildi_mi f.

\echo '== Adım 6b: etkinlik yapılır, üyenin katılımı işaretlenir'
UPDATE Etkinlikler SET durum = 'Tamamlandı' WHERE etkinlik_id = :etkinlik;
UPDATE Etkinlik_Katilimcilari SET katildi_mi = TRUE WHERE etkinlik_id = :etkinlik AND uye_id = :uye;
SELECT e.durum AS etkinlik_durumu, k.katildi_mi
  FROM Etkinlikler e JOIN Etkinlik_Katilimcilari k ON k.etkinlik_id = e.etkinlik_id
 WHERE e.etkinlik_id = :etkinlik AND k.uye_id = :uye;
-- Beklenen çıktı: 1 satır; etkinlik_durumu 'Tamamlandı', katildi_mi t.

\echo '== Adım 6c: ay sonu, bu ayın istatistikleri hesaplanır (sp_aylik_istatistik_guncelle)'
SELECT EXTRACT(YEAR FROM CURRENT_DATE)::int AS yil, EXTRACT(MONTH FROM CURRENT_DATE)::int AS ay \gset
SELECT sp_aylik_istatistik_guncelle(:yil, :ay) AS hesaplanan_uye_sayisi;
-- Beklenen çıktı: 1 satır; hesaplanan_uye_sayisi = sistemdeki toplam üye sayısı.
SELECT u.eposta, i.alinan_kitap_sayisi, i.zamaninda_iade_sayisi, i.geciken_iade_sayisi,
       i.masa_kullanim_saati, i.etkinlik_katilim_sayisi, i.puan
  FROM Okuma_Istatistikleri i JOIN Uyeler u ON u.uye_id = i.uye_id
 WHERE u.eposta = 'demo@ornek.invalid' AND i.yil = :yil AND i.ay = :ay;
-- Beklenen çıktı: 1 satır; alinan_kitap_sayisi 2 (ayın 21. gününden sonra 3, çünkü DEMO-D2 20 gün önce alınmıştı),
--   zamaninda_iade_sayisi 0, geciken_iade_sayisi 1, masa_kullanim_saati 2.00, etkinlik_katilim_sayisi 1,
--   puan = kitap x 10 - 3 + 2 + 5 = 24 (kitap sayısı 3 ise 34).

\echo '== Adım 6d: ayın ödülleri verilir (sp_ayin_odullerini_ver)'
SELECT sp_ayin_odullerini_ver(:yil, :ay) AS verilen_odul_sayisi;
SELECT a.odul_turu, u.eposta, i.alinan_kitap_sayisi, i.masa_kullanim_saati
  FROM Ayin_Odulleri a
  JOIN Okuma_Istatistikleri i ON i.istatistik_id = a.istatistik_id
  JOIN Uyeler u ON u.uye_id = i.uye_id
 WHERE i.yil = :yil AND i.ay = :ay
 ORDER BY a.odul_turu;
-- Beklenen çıktı: ödül türü başına en fazla 1 satır (en fazla 3 satır). Ödülü alan üye, kendi ölçütünde
--   ayın en yüksek değerine sahiptir; ödül sahipleri örnek verideki diğer üyelerin bu ayki hareketlerine de bağlıdır.
--   'En Düzenli Üye' ödülünü demo üye alamaz: bu ay gecikmeli iadesi vardır.
