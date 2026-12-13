-- ============================================================
-- BAĞDAT — Modül 3: Dolaşım (örnek veri)                 [BAG-10]
--
-- ÖNKOŞUL:
--   * 03_modul3_tablolar.sql kurulu (Modül 3 tabloları boş)
--   * Uyeler        : en az 8 satır
--   * Personel      : en az 2 satır
--   * Kitap_Kopyalari: durumu 'Rafta' olan en az 12 satır
--
-- Bu dosya hiçbir numarayı (uye_id, kopya_id...) elle yazmaz.
-- "En küçük numaralı ilk 8 üye, ilk 12 rafta nüsha, ilk 2 personel"
-- diye seçer; böylece Modül 1-2 verisi nasıl yüklenirse yüklensin çalışır.
-- Tüm tarihler "bugüne göre" yazılmıştır; veri eskimez.
--
-- Bir kez çalıştırılır. Tekrar denemek için en alttaki TEMİZLİK
-- bölümüne bak.
-- ============================================================

BEGIN;

-- ------------------------------------------------------------
-- 0) Güvenlik kontrolü: yeterli veri var mı, tablolar boş mu?
-- ------------------------------------------------------------
DO $$
DECLARE
    n_uye   INTEGER := (SELECT COUNT(*) FROM Uyeler);
    n_per   INTEGER := (SELECT COUNT(*) FROM Personel);
    n_kopya INTEGER := (SELECT COUNT(*) FROM Kitap_Kopyalari WHERE durum = 'Rafta');
    n_odunc INTEGER := (SELECT COUNT(*) FROM Odunc_Islemleri);
BEGIN
    IF n_uye < 8 THEN
        RAISE EXCEPTION 'Örnek veri için en az 8 üye gerekli, bulunan: %', n_uye;
    END IF;
    IF n_per < 2 THEN
        RAISE EXCEPTION 'Örnek veri için en az 2 personel gerekli, bulunan: %', n_per;
    END IF;
    IF n_kopya < 12 THEN
        RAISE EXCEPTION 'Örnek veri için durumu Rafta olan en az 12 nüsha gerekli, bulunan: %', n_kopya;
    END IF;
    IF n_odunc > 0 THEN
        RAISE EXCEPTION 'Odunc_Islemleri zaten dolu (% satır). Önce dosyanın sonundaki TEMİZLİK bölümünü çalıştır.', n_odunc;
    END IF;
END $$;


-- ------------------------------------------------------------
-- 1) Yardımcı listeler: "kaçıncı üye / nüsha / personel"
--    (geçici; işlem bitince kendiliğinden silinir)
-- ------------------------------------------------------------
CREATE TEMP TABLE t_uye ON COMMIT DROP AS
SELECT ROW_NUMBER() OVER (ORDER BY uye_id)::INTEGER AS n, uye_id
FROM Uyeler
ORDER BY uye_id
LIMIT 8;

CREATE TEMP TABLE t_per ON COMMIT DROP AS
SELECT ROW_NUMBER() OVER (ORDER BY personel_id)::INTEGER AS n, personel_id
FROM Personel
ORDER BY personel_id
LIMIT 2;

CREATE TEMP TABLE t_kopya ON COMMIT DROP AS
SELECT ROW_NUMBER() OVER (ORDER BY kopya_id)::INTEGER AS n, kopya_id, kitap_id
FROM Kitap_Kopyalari
WHERE durum = 'Rafta'
ORDER BY kopya_id
LIMIT 12;


-- ------------------------------------------------------------
-- 2) Senaryo listesi (ödünç işlemleri)
--    *_off sütunları "bugünden kaç gün sonra/önce" demek
-- ------------------------------------------------------------
CREATE TEMP TABLE t_sen (
    sen        INTEGER,   -- senaryo numarası
    uye_n      INTEGER,   -- kaçıncı üye
    kopya_n    INTEGER,   -- kaçıncı nüsha
    veren_n    INTEGER,   -- kaçıncı personel (veren)
    alan_n     INTEGER,   -- kaçıncı personel (teslim alan), açık ödüncte boş
    odunc_off  INTEGER,
    son_off    INTEGER,
    teslim_off INTEGER,   -- boşsa kitap hâlâ üyede
    uzatma     INTEGER,
    durum      VARCHAR(15)
) ON COMMIT DROP;

INSERT INTO t_sen VALUES
 -- sen uye kopya veren alan odunc  son  teslim uzatma durum
 (1,   1,  1,    1,    2,   -40,  -26, -30,   0, 'İade Edildi'),  -- zamanında iade
 (2,   2,  2,    1,    2,   -60,  -46, -41,   0, 'İade Edildi'),  -- 5 gün geç, ceza ödendi
 (3,   3,  3,    2,    1,   -35,  -21, -15,   0, 'İade Edildi'),  -- 6 gün geç, ceza ÖDENMEDİ
 (4,   4,  4,    1,    NULL, -5,    9, NULL,  0, 'Aktif'),        -- üyede, süresi var
 (5,   5,  5,    2,    NULL,-30,  -16, NULL,  0, 'Gecikmiş'),     -- üyede, süresi GEÇMİŞ
 (6,   6,  6,    1,    NULL,-10,   18, NULL,  1, 'Aktif'),        -- 1 kez uzatılmış
 (7,   7,  7,    2,    1,   -50,  -36, -36,   0, 'İade Edildi'),  -- yırtık döndü
 (8,   8,  8,    1,    NULL,-90,  -76, NULL,  0, 'Kayıp'),        -- kayboldu
 (9,   1,  9,    2,    NULL, -3,   11, NULL,  0, 'Aktif');        -- üyede (rezervasyon senaryosu için)


-- ------------------------------------------------------------
-- 3) Odunc_Islemleri
-- ------------------------------------------------------------
INSERT INTO Odunc_Islemleri
    (uye_id, kopya_id, veren_personel_id, teslim_alan_personel_id,
     odunc_tarihi, son_teslim_tarihi, teslim_edildigi_tarih, uzatma_sayisi, durum)
SELECT u.uye_id, k.kopya_id, pv.personel_id, pa.personel_id,
       CURRENT_DATE + s.odunc_off,
       CURRENT_DATE + s.son_off,
       CURRENT_DATE + s.teslim_off,      -- teslim_off boşsa sonuç da boş
       s.uzatma,
       s.durum
FROM t_sen s
JOIN t_uye   u  ON u.n  = s.uye_n
JOIN t_kopya k  ON k.n  = s.kopya_n
JOIN t_per   pv ON pv.n = s.veren_n
LEFT JOIN t_per pa ON pa.n = s.alan_n
ORDER BY s.sen;

-- Senaryo numarası -> gerçek odunc_id eşlemesi (sonraki tablolar için)
CREATE TEMP TABLE t_odunc ON COMMIT DROP AS
SELECT s.sen, o.odunc_id, o.kopya_id
FROM t_sen s
JOIN t_uye   u ON u.n = s.uye_n
JOIN t_kopya k ON k.n = s.kopya_n
JOIN Odunc_Islemleri o ON o.uye_id = u.uye_id AND o.kopya_id = k.kopya_id;


-- ------------------------------------------------------------
-- 4) Odunc_Uzatmalar (senaryo 6: üye kendisi uzattı)
-- ------------------------------------------------------------
INSERT INTO Odunc_Uzatmalar
    (odunc_id, personel_id, eski_son_tarih, yeni_son_tarih, uzatma_zamani)
SELECT o.odunc_id, NULL::INTEGER,
       CURRENT_DATE + 4, CURRENT_DATE + 18,
       (CURRENT_DATE - 2) + TIME '10:00'
FROM t_odunc o
WHERE o.sen = 6;


-- ------------------------------------------------------------
-- 5) Hasar_Kayitlari (senaryo 7: yırtık, senaryo 8: kayıp)
-- ------------------------------------------------------------
INSERT INTO Hasar_Kayitlari
    (kopya_id, odunc_id, personel_id, hasar_turu, aciklama, tespit_tarihi, tazminat_tutari)
SELECT o.kopya_id, o.odunc_id, p.personel_id,
       v.tur, v.aciklama, CURRENT_DATE + v.tespit_off, v.tutar
FROM (VALUES
        (7, 2, 'Yırtık', 'İade sırasında 40-45. sayfalar arası yırtık bulundu',  -36,  80.00),
        (8, 1, 'Kayıp',  'Üye kitabı kaybettiğini bildirdi',                      -70, 150.00)
     ) AS v(sen, per_n, tur, aciklama, tespit_off, tutar)
JOIN t_odunc o ON o.sen = v.sen
JOIN t_per   p ON p.n   = v.per_n;


-- ------------------------------------------------------------
-- 6) Cezalar
--    (örnek günlük ceza: 2,50 TL; gerçek değer Uyelik_Tipleri'nde)
-- ------------------------------------------------------------
-- 6a) Gecikme cezaları
INSERT INTO Cezalar
    (odunc_id, hasar_id, ceza_turu, gecikme_gun, toplam_tutar,
     olusma_tarihi, son_odeme_tarihi, odeme_durumu)
SELECT o.odunc_id, NULL::INTEGER, 'Gecikme', v.gun, v.gun * 2.50,
       CURRENT_DATE + v.olus_off, CURRENT_DATE + v.son_off, v.durum
FROM (VALUES
        (2, 5, -41, -27, 'Ödendi'),     -- senaryo 2: ödendi
        (3, 6, -15,  -1, 'Ödenmedi')    -- senaryo 3: ödenmedi (vadesi geçti)
     ) AS v(sen, gun, olus_off, son_off, durum)
JOIN t_odunc o ON o.sen = v.sen;

-- 6b) Hasar ve kayıp cezaları (hasar kaydından türer)
INSERT INTO Cezalar
    (odunc_id, hasar_id, ceza_turu, gecikme_gun, toplam_tutar,
     olusma_tarihi, son_odeme_tarihi, odeme_durumu)
SELECT h.odunc_id, h.hasar_id, v.tur, NULL::INTEGER, h.tazminat_tutari,
       h.tespit_tarihi, h.tespit_tarihi + 30, v.durum
FROM (VALUES
        (7, 'Hasar', 'Kısmi'),
        (8, 'Kayıp', 'Ödenmedi')
     ) AS v(sen, tur, durum)
JOIN t_odunc o         ON o.sen = v.sen
JOIN Hasar_Kayitlari h ON h.odunc_id = o.odunc_id;


-- ------------------------------------------------------------
-- 7) Ceza_Odemeleri (senaryo 2: tamamı, senaryo 7: 80 TL'nin 30'u)
-- ------------------------------------------------------------
INSERT INTO Ceza_Odemeleri
    (ceza_id, personel_id, tutar, odeme_yontemi, makbuz_no, odeme_zamani)
SELECT c.ceza_id, p.personel_id, v.tutar, v.yontem, v.makbuz,
       (CURRENT_DATE + v.gun_off) + TIME '14:30'
FROM (VALUES
        (2, 'Gecikme', 1, 12.50, 'Nakit', 'MKB-ORNEK-0001', -40),
        (7, 'Hasar',   1, 30.00, 'Kart',  'MKB-ORNEK-0002', -30)
     ) AS v(sen, tur, per_n, tutar, yontem, makbuz, gun_off)
JOIN t_odunc o ON o.sen = v.sen
JOIN Cezalar c ON c.odunc_id = o.odunc_id AND c.ceza_turu = v.tur
JOIN t_per   p ON p.n = v.per_n;


-- ------------------------------------------------------------
-- 8) Kitap_Rezervasyonlari
--    R1 sırada bekliyor | R2 hazır, süresi var | R3 hazır, SÜRESİ GEÇMİŞ
--    R4 teslim alındı   | R5 iptal             | R6 süresi doldu
-- ------------------------------------------------------------
INSERT INTO Kitap_Rezervasyonlari
    (uye_id, kitap_id, ayrilan_kopya_id, talep_zamani, durum, son_alma_zamani)
SELECT u.uye_id, k.kitap_id,
       CASE WHEN v.ayrildi THEN k.kopya_id END,
       NOW() + v.talep_off * INTERVAL '1 day',
       v.durum,
       NOW() + v.son_aralik
FROM (VALUES
        (2,  9, FALSE,  -2, 'Beklemede',     NULL::INTERVAL),
        (4, 10, TRUE,   -4, 'Hazır',         INTERVAL '1 day'),
        (6, 11, TRUE,   -6, 'Hazır',         INTERVAL '-2 days'),
        (1,  1, TRUE,  -45, 'Teslim Alındı', INTERVAL '-40 days'),
        (5, 12, FALSE,  -8, 'İptal',         NULL::INTERVAL),
        (3, 12, TRUE,  -20, 'Süresi Doldu',  INTERVAL '-12 days')
     ) AS v(uye_n, kopya_n, ayrildi, talep_off, durum, son_aralik)
JOIN t_uye   u ON u.n = v.uye_n
JOIN t_kopya k ON k.n = v.kopya_n;


-- ------------------------------------------------------------
-- 9) Nüshaların durumunu defterlerle TUTARLI yap
--    (BAG-11'deki yordamlar bunu otomatik yapacak)
-- ------------------------------------------------------------
UPDATE Kitap_Kopyalari k SET durum = 'Ödünçte'
FROM t_odunc o WHERE o.kopya_id = k.kopya_id AND o.sen IN (4, 5, 6, 9);

UPDATE Kitap_Kopyalari k SET durum = 'Hasarlı'
FROM t_odunc o WHERE o.kopya_id = k.kopya_id AND o.sen = 7;

UPDATE Kitap_Kopyalari k SET durum = 'Kayıp'
FROM t_odunc o WHERE o.kopya_id = k.kopya_id AND o.sen = 8;

UPDATE Kitap_Kopyalari k SET durum = 'Rezerve'
FROM Kitap_Rezervasyonlari r
WHERE r.ayrilan_kopya_id = k.kopya_id AND r.durum = 'Hazır';


-- ------------------------------------------------------------
-- 10) Özet: beklenen sayılar
--     Odunc_Islemleri 9 | Odunc_Uzatmalar 1 | Kitap_Rezervasyonlari 6
--     Hasar_Kayitlari 2 | Cezalar 4         | Ceza_Odemeleri 2
-- ------------------------------------------------------------
SELECT 'Odunc_Islemleri' AS tablo, COUNT(*) AS satir FROM Odunc_Islemleri
UNION ALL SELECT 'Odunc_Uzatmalar',       COUNT(*) FROM Odunc_Uzatmalar
UNION ALL SELECT 'Kitap_Rezervasyonlari', COUNT(*) FROM Kitap_Rezervasyonlari
UNION ALL SELECT 'Hasar_Kayitlari',       COUNT(*) FROM Hasar_Kayitlari
UNION ALL SELECT 'Cezalar',               COUNT(*) FROM Cezalar
UNION ALL SELECT 'Ceza_Odemeleri',        COUNT(*) FROM Ceza_Odemeleri;

COMMIT;


-- ============================================================
-- TEMİZLİK (yeniden denemek için; ÇALIŞTIRMAK İÇİN başındaki -- işaretlerini kaldır)
-- Modül 3 tablolarını boşaltır ve nüshaları 'Rafta'ya geri çevirir.
-- DİKKAT: Sadece örnek veri varken kullan!
-- ============================================================
-- BEGIN;
-- TRUNCATE Ceza_Odemeleri, Cezalar, Hasar_Kayitlari, Kitap_Rezervasyonlari,
--          Odunc_Uzatmalar, Odunc_Islemleri RESTART IDENTITY;
-- UPDATE Kitap_Kopyalari SET durum = 'Rafta'
--  WHERE durum IN ('Ödünçte', 'Hasarlı', 'Kayıp', 'Rezerve');
-- COMMIT;
