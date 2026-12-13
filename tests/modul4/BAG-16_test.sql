\set ON_ERROR_STOP on
BEGIN;

-- Rapor sorgularının tamamı hatasız çalışmalı
\i sql/04_modul4/04_queries.sql

DO $$
DECLARE
    v_salon_sayisi INTEGER;
    v_s2_sayisi INTEGER;
    v_etkinlik_sayisi INTEGER;
    v_s3_sayisi INTEGER;
    v_s4_sayisi INTEGER;
    v_odul_sayisi INTEGER;
    v_s5_sayisi INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_salon_sayisi
    FROM Calisma_Salonlari;

    IF v_salon_sayisi = 0 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: S1 için salon verisi bulunamadı';
    END IF;

    -- S2: Masası olmasa da her salon listelenmeli
    SELECT COUNT(*) INTO v_s2_sayisi
    FROM (
        SELECT s.salon_id
        FROM Calisma_Salonlari s
        LEFT JOIN Masalar m ON m.salon_id = s.salon_id
        GROUP BY s.salon_id
    ) q;

    IF v_s2_sayisi <> v_salon_sayisi THEN
        RAISE EXCEPTION 'TEST BASARISIZ: S2 bütün salonları listelemedi';
    END IF;

    -- S3: Her etkinlik için katılımcı sayısı gösterilmeli
    SELECT COUNT(*) INTO v_etkinlik_sayisi
    FROM Etkinlikler;

    SELECT COUNT(*) INTO v_s3_sayisi
    FROM (
        SELECT e.etkinlik_id
        FROM Etkinlikler e
        LEFT JOIN Etkinlik_Katilimcilari k
          ON k.etkinlik_id = e.etkinlik_id
        GROUP BY e.etkinlik_id
    ) q;

    IF v_etkinlik_sayisi = 0 OR v_s3_sayisi <> v_etkinlik_sayisi THEN
        RAISE EXCEPTION 'TEST BASARISIZ: S3 etkinlikleri doğru listelemedi';
    END IF;

    -- S4: İstatistikler üye bilgileriyle eşleşmeli
    SELECT COUNT(*) INTO v_s4_sayisi
    FROM Okuma_Istatistikleri o
    JOIN Uyeler u ON u.uye_id = o.uye_id;

    IF v_s4_sayisi = 0 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: S4 için istatistik verisi bulunamadı';
    END IF;

    -- S4: Puanlar azalan sırada olmalı
    IF EXISTS (
        SELECT 1
        FROM (
            SELECT
                o.puan,
                LAG(o.puan) OVER (ORDER BY o.puan DESC) AS onceki_puan
            FROM Okuma_Istatistikleri o
            JOIN Uyeler u ON u.uye_id = o.uye_id
        ) sirali
        WHERE onceki_puan < puan
    ) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: S4 puan sıralaması azalan değil';
    END IF;

    -- S5: Ödüller üye bilgileriyle eşleşmeli
    SELECT COUNT(*) INTO v_odul_sayisi
    FROM Ayin_Odulleri;

    SELECT COUNT(*) INTO v_s5_sayisi
    FROM Ayin_Odulleri a
    JOIN Okuma_Istatistikleri o ON o.istatistik_id = a.istatistik_id
    JOIN Uyeler u ON u.uye_id = o.uye_id;

    IF v_odul_sayisi = 0 OR v_s5_sayisi <> v_odul_sayisi THEN
        RAISE EXCEPTION 'TEST BASARISIZ: S5 ödülleri üyelerle eşleştiremedi';
    END IF;

    RAISE NOTICE 'BAG-16 queries testleri geçti';
END;
$$;

ROLLBACK;
