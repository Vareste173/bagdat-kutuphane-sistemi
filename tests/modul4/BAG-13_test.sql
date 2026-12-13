BEGIN;

DO $$
DECLARE
    v_tablo_sayisi INTEGER;
    v_sube_id INTEGER;
    v_personel_id INTEGER;
    v_uye_a INTEGER;
    v_uye_b INTEGER;
    v_salon_id INTEGER;
    v_masa_a INTEGER;
    v_masa_b INTEGER;
    v_etkinlik_id INTEGER;
    v_istatistik_id INTEGER;
    v_reddedildi BOOLEAN;
    v_baslangic TIMESTAMP := TIMESTAMP '2099-01-03 10:00:00';
BEGIN
    -- Test 1: Modül 4'ün 7 tablosu oluşmuş olmalı
    SELECT COUNT(*) INTO v_tablo_sayisi
    FROM information_schema.tables
    WHERE table_schema = 'public'
      AND table_name IN (
          'calisma_salonlari',
          'masalar',
          'masa_rezervasyonlari',
          'etkinlikler',
          'etkinlik_katilimcilari',
          'okuma_istatistikleri',
          'ayin_odulleri'
      );

    IF v_tablo_sayisi <> 7 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: 7 tablo bekleniyordu, bulunan: %',
            v_tablo_sayisi;
    END IF;

    RAISE NOTICE 'OK: Modül 4 için 7 tablo mevcut';

    -- Test verisi için Modül 1 kayıtlarını seç
    SELECT MIN(sube_id) INTO v_sube_id FROM Subeler;
    SELECT MIN(personel_id) INTO v_personel_id FROM Personel;
    SELECT MIN(uye_id) INTO v_uye_a FROM Uyeler;
    SELECT MIN(uye_id) INTO v_uye_b
    FROM Uyeler
    WHERE uye_id <> v_uye_a;

    IF v_sube_id IS NULL OR v_personel_id IS NULL
       OR v_uye_a IS NULL OR v_uye_b IS NULL THEN
        RAISE EXCEPTION
            'TEST VERİSİ EKSİK: Şube, personel ve en az iki üye gerekli';
    END IF;

    -- Test salonu ve iki masa oluştur
    INSERT INTO Calisma_Salonlari
        (sube_id, salon_adi, kapasite, sessiz_mi, grup_calismasi_mi)
    VALUES
        (v_sube_id, 'TEST_MOD4_' || txid_current(), 10, FALSE, FALSE)
    RETURNING salon_id INTO v_salon_id;

    INSERT INTO Masalar (salon_id, masa_numarasi)
    VALUES (v_salon_id, 'TEST-A')
    RETURNING masa_id INTO v_masa_a;

    INSERT INTO Masalar (salon_id, masa_numarasi)
    VALUES (v_salon_id, 'TEST-B')
    RETURNING masa_id INTO v_masa_b;

    -- Test 2: Geçerli masa rezervasyonu kabul edilmeli
    INSERT INTO Masa_Rezervasyonlari
        (uye_id, masa_id, baslangic_saati, bitis_saati)
    VALUES
        (v_uye_a, v_masa_a, v_baslangic, v_baslangic + INTERVAL '1 hour');

    RAISE NOTICE 'OK: Geçerli masa rezervasyonu oluşturuldu';

    -- Test 3: Aynı masa için çakışan rezervasyon reddedilmeli
    BEGIN
        INSERT INTO Masa_Rezervasyonlari
            (uye_id, masa_id, baslangic_saati, bitis_saati)
        VALUES
            (v_uye_b, v_masa_a, v_baslangic, v_baslangic + INTERVAL '1 hour');

        RAISE EXCEPTION
            'TEST BASARISIZ: Aynı masaya çakışan rezervasyon kabul edildi';
    EXCEPTION WHEN exclusion_violation THEN
        RAISE NOTICE 'OK: Aynı masadaki çakışma reddedildi';
    END;

    -- Test 4: Aynı üyenin başka masada çakışan rezervasyonu reddedilmeli
    BEGIN
        INSERT INTO Masa_Rezervasyonlari
            (uye_id, masa_id, baslangic_saati, bitis_saati)
        VALUES
            (v_uye_a, v_masa_b, v_baslangic, v_baslangic + INTERVAL '1 hour');

        RAISE EXCEPTION
            'TEST BASARISIZ: Üyenin çakışan ikinci rezervasyonu kabul edildi';
    EXCEPTION WHEN exclusion_violation THEN
        RAISE NOTICE 'OK: Üyenin çakışan ikinci rezervasyonu reddedildi';
    END;

    -- Test 5: Bitiş zamanı başlangıçtan sonra olmalı
    BEGIN
        INSERT INTO Masa_Rezervasyonlari
            (uye_id, masa_id, baslangic_saati, bitis_saati)
        VALUES
            (v_uye_b, v_masa_b, v_baslangic, v_baslangic);

        RAISE EXCEPTION
            'TEST BASARISIZ: Geçersiz rezervasyon süresi kabul edildi';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: Geçersiz rezervasyon süresi reddedildi';
    END;

    -- Test 6: Salon kapasitesini aşan etkinlik reddedilmeli
    v_reddedildi := FALSE;

    BEGIN
        INSERT INTO Etkinlikler (
            sube_id, salon_id, olusturan_personel_id, baslik,
            baslangic_zamani, bitis_zamani, kontenjan
        )
        VALUES (
            v_sube_id, v_salon_id, v_personel_id, 'TEST kapasite aşımı',
            v_baslangic, v_baslangic + INTERVAL '1 hour', 11
        );
    EXCEPTION WHEN raise_exception THEN
        v_reddedildi := TRUE;
    END;

    IF NOT v_reddedildi THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Salon kapasitesini aşan etkinlik kabul edildi';
    END IF;

    RAISE NOTICE 'OK: Salon kapasitesini aşan etkinlik reddedildi';

    -- Test 7: Geçerli etkinlik oluşturulabilmeli
    INSERT INTO Etkinlikler (
        sube_id, salon_id, olusturan_personel_id, baslik,
        baslangic_zamani, bitis_zamani, kontenjan
    )
    VALUES (
        v_sube_id, v_salon_id, v_personel_id, 'TEST etkinlik',
        v_baslangic + INTERVAL '1 day',
        v_baslangic + INTERVAL '1 day 1 hour',
        1
    )
    RETURNING etkinlik_id INTO v_etkinlik_id;

    RAISE NOTICE 'OK: Geçerli etkinlik oluşturuldu';

    -- Test 8: Kontenjanı aşan katılımcı reddedilmeli
    INSERT INTO Etkinlik_Katilimcilari (etkinlik_id, uye_id)
    VALUES (v_etkinlik_id, v_uye_a);

    v_reddedildi := FALSE;

    BEGIN
        INSERT INTO Etkinlik_Katilimcilari (etkinlik_id, uye_id)
        VALUES (v_etkinlik_id, v_uye_b);
    EXCEPTION WHEN raise_exception THEN
        v_reddedildi := TRUE;
    END;

    IF NOT v_reddedildi THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Etkinlik kontenjanını aşan kayıt kabul edildi';
    END IF;

    RAISE NOTICE 'OK: Etkinlik kontenjanını aşan kayıt reddedildi';

    -- Test 9: Geçersiz istatistik ayı reddedilmeli
    v_reddedildi := FALSE;

    BEGIN
        INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay)
        VALUES (v_uye_a, 2099, 13);
    EXCEPTION WHEN check_violation THEN
        v_reddedildi := TRUE;
    END;

    IF NOT v_reddedildi THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Geçersiz istatistik ayı kabul edildi';
    END IF;

    RAISE NOTICE 'OK: Geçersiz istatistik ayı reddedildi';

    -- Test 10: Geçersiz ödül türü reddedilmeli
    INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay)
    VALUES (v_uye_a, 2099, 1)
    RETURNING istatistik_id INTO v_istatistik_id;

    v_reddedildi := FALSE;

    BEGIN
        INSERT INTO Ayin_Odulleri
            (istatistik_id, odul_turu, verilme_tarihi)
        VALUES
            (v_istatistik_id, 'Geçersiz Ödül', CURRENT_DATE);
    EXCEPTION WHEN check_violation THEN
        v_reddedildi := TRUE;
    END;

    IF NOT v_reddedildi THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: Geçersiz ödül türü kabul edildi';
    END IF;

    RAISE NOTICE 'OK: Geçersiz ödül türü reddedildi';
    RAISE NOTICE 'TÜM MODÜL 4 DDL TESTLERİ GEÇTİ';
END;
$$;

ROLLBACK;
