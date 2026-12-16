-- =====================================================================
-- BAĞDAT demo senaryosu (ORTAK DOSYA)
-- Çalıştırma (depo kökünden, temiz kurulumdan sonra):  psql -d bagdat_test -f docs/demo_senaryosu.sql
-- Her adım sahibi kendi bölümünü "-- ===== ... =====" başlığıyla sona ekler.
-- Her adımın altında "Beklenen çıktı" yorumu vardır.
-- Not: dosya veri bırakır; ikinci kez çalıştırmak için önce bash tests/run_all.sh ile temiz kurulum yapın.
-- =====================================================================

-- ===== Dolaşım adımları (Adım 3-4) [BAG-29] =====

\echo '== Hazırlık: demo üyelik tipi, üye, şube, kitap ve 3 nüsha'
INSERT INTO Uyelik_Tipleri (tip_adi, max_kitap_hakki, max_odunc_gun, max_uzatma_sayisi, gunluk_ceza_tutari)
VALUES ('DEMO_TIP', 3, 14, 1, 2.50);
INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
SELECT uyelik_tipi_id, 'Demo', 'Dolasim', 'demo.dolasim@example.com', 'x'
  FROM Uyelik_Tipleri WHERE tip_adi = 'DEMO_TIP';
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

SELECT uye_id      AS uye      FROM Uyeler          WHERE eposta = 'demo.dolasim@example.com' \gset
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
-- Beklenen çıktı: 1 satır; barkod DEMO-D1, odunc_tarihi bugün, son_teslim_tarihi bugün + 14 gün,
--                 durum 'Aktif', nusha_durumu 'Ödünçte'.

-- ---------------------------------------------------------------------
-- Adım 3b: süre uzatma (sp_sure_uzat)
-- ---------------------------------------------------------------------
\echo '== Adım 3b: sp_sure_uzat ile süre uzatılır'
SELECT sp_sure_uzat(:odunc1, :personel) AS yeni_son_teslim;
-- Beklenen çıktı: yeni_son_teslim = bugün + 28 gün (14 + üyelik tipinin 14 günlük uzatması).

SELECT o.son_teslim_tarihi, o.uzatma_sayisi, u.eski_son_tarih, u.yeni_son_tarih
  FROM Odunc_Islemleri o JOIN Odunc_Uzatmalar u ON u.odunc_id = o.odunc_id
 WHERE o.odunc_id = :odunc1;
-- Beklenen çıktı: 1 satır; uzatma_sayisi 1, eski_son_tarih bugün + 14, yeni_son_tarih = son_teslim_tarihi = bugün + 28.

\echo '== Adım 3c: ikinci uzatma denemesi reddedilir'
DO $$
BEGIN
    PERFORM sp_sure_uzat(
        (SELECT o.odunc_id FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
          WHERE kk.barkod = 'DEMO-D1' AND o.teslim_edildigi_tarih IS NULL), NULL);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'ENGEL (beklenen): %', SQLERRM;
END $$;
-- Beklenen çıktı: NOTICE:  ENGEL (beklenen): Uzatma hakkı dolu (1 / 1)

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
-- Beklenen çıktı: 1 satır; ceza_turu 'Gecikme', gecikme_gun 5, toplam_tutar 12.50 (5 gün x 2,50),
--                 odeme_durumu 'Ödenmedi', nusha_durumu 'Rafta'.

\echo '== Adım 4c: cezası ödenmemiş üyeye yeni ödünç verilmez'
DO $$
BEGIN
    PERFORM sp_odunc_ver(
        (SELECT uye_id FROM Uyeler WHERE eposta = 'demo.dolasim@example.com'),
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
VALUES (:ceza1, :personel, 12.50, 'Nakit', 'DEMO-MAKBUZ-1');
UPDATE Cezalar SET odeme_durumu = 'Ödendi' WHERE ceza_id = :ceza1;
SELECT c.ceza_id, c.toplam_tutar, c.odeme_durumu, od.tutar AS odenen, od.odeme_yontemi, od.makbuz_no
  FROM Cezalar c JOIN Ceza_Odemeleri od ON od.ceza_id = c.ceza_id
 WHERE c.ceza_id = :ceza1;
-- Beklenen çıktı: 1 satır; toplam_tutar 12.50, odeme_durumu 'Ödendi', odenen 12.50, 'Nakit', 'DEMO-MAKBUZ-1'.

\echo '== Adım 4e: ceza ödendikten sonra üye yeniden ödünç alabilir'
SELECT sp_odunc_ver(:uye, :kopya3, :personel) AS odunc3 \gset
SELECT kk.barkod, o.durum, o.son_teslim_tarihi, o.uzatma_sayisi
  FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
 WHERE o.uye_id = :uye
 ORDER BY kk.barkod;
-- Beklenen çıktı: 3 satır; DEMO-D1 'Aktif' (uzatma_sayisi 1, bugün + 28),
--                 DEMO-D2 'İade Edildi', DEMO-D3 'Aktif' (bugün + 14).