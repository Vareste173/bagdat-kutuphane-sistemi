BEGIN;

DO $$
DECLARE
    v_salon INTEGER;
    v_masa INTEGER;
    v_rezervasyon INTEGER;
    v_etkinlik INTEGER;
    v_katilimci INTEGER;
    v_istatistik INTEGER;
    v_odul INTEGER;
BEGIN
    -- Seed verilerinin beklenen sayıda yüklendiğini kontrol et
    SELECT COUNT(*) INTO v_salon FROM Calisma_Salonlari;
    SELECT COUNT(*) INTO v_masa FROM Masalar;
    SELECT COUNT(*) INTO v_rezervasyon FROM Masa_Rezervasyonlari;
    SELECT COUNT(*) INTO v_etkinlik FROM Etkinlikler;
    SELECT COUNT(*) INTO v_katilimci FROM Etkinlik_Katilimcilari;
    SELECT COUNT(*) INTO v_istatistik FROM Okuma_Istatistikleri;
    SELECT COUNT(*) INTO v_odul FROM Ayin_Odulleri;

    IF v_salon <> 4 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: 4 salon bekleniyordu, bulunan: %', v_salon;
    END IF;

    IF v_masa <> 7 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: 7 masa bekleniyordu, bulunan: %', v_masa;
    END IF;

    IF v_rezervasyon <> 3 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: 3 rezervasyon bekleniyordu, bulunan: %',
            v_rezervasyon;
    END IF;

    IF v_etkinlik <> 2 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: 2 etkinlik bekleniyordu, bulunan: %',
            v_etkinlik;
    END IF;

    IF v_katilimci <> 5 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: 5 katılımcı bekleniyordu, bulunan: %',
            v_katilimci;
    END IF;

    IF v_istatistik <> 5 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: 5 istatistik bekleniyordu, bulunan: %',
            v_istatistik;
    END IF;

    IF v_odul <> 2 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: 2 ödül bekleniyordu, bulunan: %', v_odul;
    END IF;

    RAISE NOTICE 'OK: Seed kayıt sayıları doğru';

    -- Etkinlik kontenjanı salon kapasitesini aşmamalı
    IF EXISTS (
        SELECT 1
        FROM Etkinlikler e
        JOIN Calisma_Salonlari s ON s.salon_id = e.salon_id
        WHERE e.kontenjan IS NOT NULL
          AND e.kontenjan > s.kapasite
    ) THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Etkinlik kontenjanı salon kapasitesini aşıyor';
    END IF;

    -- Katılımcı sayısı etkinlik kontenjanını aşmamalı
    IF EXISTS (
        SELECT 1
        FROM Etkinlikler e
        WHERE e.kontenjan IS NOT NULL
          AND (
              SELECT COUNT(*)
              FROM Etkinlik_Katilimcilari k
              WHERE k.etkinlik_id = e.etkinlik_id
                AND k.durum = 'Kayıtlı'
          ) > e.kontenjan
    ) THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Katılımcı sayısı etkinlik kontenjanını aşıyor';
    END IF;

    RAISE NOTICE 'OK: Etkinlik kontenjanları tutarlı';

    -- Seed puanlarının formülle uyuştuğunu kontrol et
    IF EXISTS (
        SELECT 1
        FROM Okuma_Istatistikleri
        WHERE puan <> ROUND(
            alinan_kitap_sayisi * 10
            + zamaninda_iade_sayisi * 5
            - geciken_iade_sayisi * 3
            + masa_kullanim_saati
            + etkinlik_katilim_sayisi * 5
        )
    ) THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: İstatistik puanı formülle uyuşmuyor';
    END IF;

    RAISE NOTICE 'OK: Seed puanları doğru';
    RAISE NOTICE 'BAG-14 seed testleri geçti';
END;
$$;

ROLLBACK;
