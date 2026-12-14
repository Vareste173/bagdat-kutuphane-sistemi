-- BAGDAT-40: Modül 4 v_salon_doluluk görünümü testi.
-- Önkoşul: Modül 1 tabloları ve Modül 4 DDL, seed, logic dosyaları kurulmuş olmalı.
\set ON_ERROR_STOP on

BEGIN;

DO $$
DECLARE
    v_sube INTEGER;
    v_uye INTEGER;
    v_salon INTEGER;
    v_bos_salon INTEGER;
    v_masa_giris INTEGER;
    v_masa_rezervasyon INTEGER;
    v_masa_gecmis INTEGER;
    v_rezervasyon INTEGER;
    v_baslangic TIMESTAMP := LOCALTIMESTAMP - INTERVAL '30 minutes';
    v_dolu_masa_sayisi INTEGER;
    v_dolu_koltuk_sayisi BIGINT;
    v_doluluk_yuzdesi NUMERIC;
    v_bos_koltuk_sayisi BIGINT;
    v_bos_yuzde NUMERIC;
BEGIN
    SELECT sube_id INTO STRICT v_sube
      FROM Subeler
     ORDER BY sube_id
     LIMIT 1;

    SELECT uye_id INTO STRICT v_uye
      FROM Uyeler
     WHERE durum = 'Aktif'
       AND (uyelik_bitis_tarihi IS NULL OR uyelik_bitis_tarihi >= CURRENT_DATE)
     ORDER BY uye_id
     LIMIT 1;

    INSERT INTO Calisma_Salonlari (
        sube_id, salon_adi, kapasite, sessiz_mi, grup_calismasi_mi
    )
    VALUES (
        v_sube, 'BAG-40-doluluk-' || txid_current(), 10, TRUE, FALSE
    )
    RETURNING salon_id INTO v_salon;

    INSERT INTO Calisma_Salonlari (
        sube_id, salon_adi, kapasite, sessiz_mi, grup_calismasi_mi
    )
    VALUES (
        v_sube, 'BAG-40-bos-' || txid_current(), 8, TRUE, FALSE
    )
    RETURNING salon_id INTO v_bos_salon;

    INSERT INTO Masalar (salon_id, masa_numarasi, koltuk_sayisi)
    VALUES (v_salon, 'GIRIS', 4)
    RETURNING masa_id INTO v_masa_giris;

    INSERT INTO Masalar (salon_id, masa_numarasi, koltuk_sayisi)
    VALUES (v_salon, 'REZ', 2)
    RETURNING masa_id INTO v_masa_rezervasyon;

    INSERT INTO Masalar (salon_id, masa_numarasi, koltuk_sayisi)
    VALUES (v_salon, 'GECMIS', 1)
    RETURNING masa_id INTO v_masa_gecmis;

    INSERT INTO Masa_Rezervasyonlari (
        uye_id, masa_id, baslangic_saati, bitis_saati, giris_zamani, durum
    )
    VALUES (
        v_uye, v_masa_giris,
        v_baslangic, v_baslangic + INTERVAL '1 hour',
        v_baslangic, 'Giriş Yapıldı'
    );

    INSERT INTO Masa_Rezervasyonlari (
        uye_id, masa_id, baslangic_saati, bitis_saati, durum
    )
    VALUES (
        v_uye, v_masa_rezervasyon,
        LOCALTIMESTAMP + INTERVAL '3 days',
        LOCALTIMESTAMP + INTERVAL '4 days',
        'Aktif'
    );

    INSERT INTO Masa_Rezervasyonlari (
        uye_id, masa_id, baslangic_saati, bitis_saati, giris_zamani, durum
    )
    VALUES (
        v_uye, v_masa_gecmis,
        v_baslangic - INTERVAL '3 hours',
        v_baslangic - INTERVAL '2 hours',
        v_baslangic - INTERVAL '3 hours',
        'Giriş Yapıldı'
    );

    SELECT dolu_masa_sayisi, dolu_koltuk_sayisi, doluluk_yuzdesi
      INTO STRICT v_dolu_masa_sayisi, v_dolu_koltuk_sayisi, v_doluluk_yuzdesi
      FROM v_salon_doluluk
     WHERE salon_id = v_salon;

    IF v_dolu_masa_sayisi <> 1
       OR v_dolu_koltuk_sayisi <> 4
       OR v_doluluk_yuzdesi <> 40 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: doluluk 1 masa, 4 koltuk ve %%40 olmalıydı; bulunan %, %, %',
            v_dolu_masa_sayisi, v_dolu_koltuk_sayisi, v_doluluk_yuzdesi;
    END IF;

    SELECT dolu_koltuk_sayisi, doluluk_yuzdesi
      INTO STRICT v_bos_koltuk_sayisi, v_bos_yuzde
      FROM v_salon_doluluk
     WHERE salon_id = v_bos_salon;

    IF v_bos_koltuk_sayisi <> 0 OR v_bos_yuzde <> 0 THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: boş salon doluluğu 0 olmalıydı; bulunan %, %',
            v_bos_koltuk_sayisi, v_bos_yuzde;
    END IF;

    RAISE NOTICE 'OK: v_salon_doluluk aktif girişleri ve boş salonu doğru hesaplıyor';
END;
$$;

ROLLBACK;
