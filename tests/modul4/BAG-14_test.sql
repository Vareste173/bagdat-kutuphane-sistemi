BEGIN;

DO $$
DECLARE
    v_sayi INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_sayi FROM Calisma_Salonlari;
    IF v_sayi <> 4 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: 4 salon bekleniyordu, bulunan: %', v_sayi;
    END IF;
    RAISE NOTICE 'OK: 4 çalışma salonu yüklendi';

    SELECT COUNT(*) INTO v_sayi FROM Masalar;
    IF v_sayi <> 7 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: 7 masa bekleniyordu, bulunan: %', v_sayi;
    END IF;
    RAISE NOTICE 'OK: 7 masa yüklendi';

    SELECT COUNT(*) INTO v_sayi FROM Masa_Rezervasyonlari;
    IF v_sayi <> 3 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: 3 masa rezervasyonu bekleniyordu, bulunan: %', v_sayi;
    END IF;
    RAISE NOTICE 'OK: 3 masa rezervasyonu yüklendi';

    SELECT COUNT(*) INTO v_sayi FROM Etkinlikler;
    IF v_sayi <> 2 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: 2 etkinlik bekleniyordu, bulunan: %', v_sayi;
    END IF;
    RAISE NOTICE 'OK: 2 etkinlik yüklendi';

    SELECT COUNT(*) INTO v_sayi FROM Etkinlik_Katilimcilari;
    IF v_sayi <> 5 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: 5 katılımcı bekleniyordu, bulunan: %', v_sayi;
    END IF;
    RAISE NOTICE 'OK: 5 etkinlik katılımı yüklendi';

    SELECT COUNT(*) INTO v_sayi FROM Okuma_Istatistikleri;
    IF v_sayi <> 5 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: 5 istatistik bekleniyordu, bulunan: %', v_sayi;
    END IF;
    RAISE NOTICE 'OK: 5 okuma istatistiği yüklendi';

    SELECT COUNT(*) INTO v_sayi FROM Ayin_Odulleri;
    IF v_sayi <> 2 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: 2 ödül bekleniyordu, bulunan: %', v_sayi;
    END IF;
    RAISE NOTICE 'OK: 2 aylık ödül yüklendi';

    IF EXISTS (
        SELECT 1
        FROM Etkinlikler e
        JOIN Calisma_Salonlari s ON s.salon_id = e.salon_id
        WHERE e.kontenjan IS NOT NULL
          AND e.kontenjan > s.kapasite
    ) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: Salon kapasitesini aşan etkinlik var';
    END IF;
    RAISE NOTICE 'OK: Etkinlik kontenjanları salon kapasitesini aşmıyor';

    RAISE NOTICE 'TÜM BAG-14 SEED TESTLERİ GEÇTİ';
END;
$$;

ROLLBACK;
