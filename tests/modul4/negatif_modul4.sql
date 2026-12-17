-- =====================================================================
-- BAG-28 | Modül 4 negatif testleri (reddedilmesi gereken durumlar)
-- Çalıştırma (depo kökünden): psql -d bagdat_test -v ON_ERROR_STOP=1 -f tests/modul4/negatif_modul4.sql
-- BAG-53_test.sql yordam ve iş kuralı hatalarını kapsar; bu dosya kalan tablo kısıtlarını
-- (UNIQUE, CHECK, NOT NULL, FK, RESTRICT, EXCLUDE) kapsar. Her deneme beklenen SQLSTATE ile reddedilmelidir.
-- Hepsi tek işlemde çalışır ve sonunda ROLLBACK yapılır (veritabanı kirlenmez).
-- =====================================================================
\set ON_ERROR_STOP on

BEGIN;

CREATE OR REPLACE FUNCTION pg_temp.hb(p_sql TEXT, p_sqlstate TEXT, p_aciklama TEXT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_sqlstate TEXT;
    v_mesaj TEXT;
BEGIN
    BEGIN
        EXECUTE p_sql;
    EXCEPTION WHEN OTHERS THEN
        v_sqlstate := SQLSTATE;
        v_mesaj := SQLERRM;
    END;
    IF v_sqlstate IS NULL THEN
        RAISE EXCEPTION 'TEST BASARISIZ: % hata vermeden tamamlandı', p_aciklama;
    END IF;
    IF v_sqlstate <> p_sqlstate THEN
        RAISE EXCEPTION 'TEST BASARISIZ: % için SQLSTATE % bekleniyordu; gelen %: %',
            p_aciklama, p_sqlstate, v_sqlstate, v_mesaj;
    END IF;
    RAISE NOTICE 'OK: % (%)', p_aciklama, v_sqlstate;
END;
$$;

DO $$
DECLARE
    v_sube INTEGER; v_personel INTEGER; v_tip INTEGER; v_uye INTEGER;
    v_salon INTEGER; v_masa INTEGER; v_etkinlik INTEGER; v_ist INTEGER;
    v_ad TEXT := 'NEG4-' || txid_current();
    v_t1 TIMESTAMP := TIMESTAMP '2098-06-01 10:00:00';
    v_yil INTEGER := EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER + 2000;
    v_yok INTEGER := 2147483647;
BEGIN
    -- ---------- Test verisi (işlem sonunda geri alınır) ----------
    SELECT sube_id INTO STRICT v_sube FROM Subeler ORDER BY sube_id LIMIT 1;
    SELECT personel_id INTO STRICT v_personel FROM Personel WHERE sube_id = v_sube ORDER BY personel_id LIMIT 1;
    SELECT uyelik_tipi_id INTO STRICT v_tip FROM Uyelik_Tipleri ORDER BY uyelik_tipi_id LIMIT 1;

    INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
    VALUES (v_tip, 'Neg', 'Test', v_ad || '@ornek.invalid', 'x') RETURNING uye_id INTO v_uye;
    INSERT INTO Calisma_Salonlari (sube_id, salon_adi, kapasite)
    VALUES (v_sube, v_ad, 10) RETURNING salon_id INTO v_salon;
    INSERT INTO Masalar (salon_id, masa_numarasi) VALUES (v_salon, 'N1') RETURNING masa_id INTO v_masa;
    INSERT INTO Etkinlikler (sube_id, salon_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani, kontenjan)
    VALUES (v_sube, v_salon, v_personel, v_ad, v_t1, v_t1 + INTERVAL '1 hour', 5) RETURNING etkinlik_id INTO v_etkinlik;
    INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati)
    VALUES (v_uye, v_masa, v_t1, v_t1 + INTERVAL '1 hour');
    INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay) VALUES (v_uye, v_yil, 1) RETURNING istatistik_id INTO v_ist;
    INSERT INTO Ayin_Odulleri (istatistik_id, odul_turu, verilme_tarihi) VALUES (v_ist, 'Ayın Okuru', CURRENT_DATE);
    INSERT INTO Etkinlik_Katilimcilari (etkinlik_id, uye_id) VALUES (v_etkinlik, v_uye);

    -- ---------- Calisma_Salonlari ----------
    PERFORM pg_temp.hb(format('INSERT INTO Calisma_Salonlari (sube_id, salon_adi, kapasite) VALUES (%s, %L, 5)', v_sube, v_ad),
        '23505', 'salon adi tekrar');
    PERFORM pg_temp.hb(format('INSERT INTO Calisma_Salonlari (sube_id, salon_adi, kapasite, durum) VALUES (%s, %L, 5, %L)', v_sube, v_ad || 'a', 'Kapalı'),
        '23514', 'salon durum gecersiz');
    PERFORM pg_temp.hb(format('INSERT INTO Calisma_Salonlari (sube_id, salon_adi, kapasite, sessiz_mi, grup_calismasi_mi) VALUES (%s, %L, 5, TRUE, TRUE)', v_sube, v_ad || 'b'),
        '23514', 'salon hem sessiz hem grup');
    PERFORM pg_temp.hb(format('INSERT INTO Calisma_Salonlari (sube_id, salon_adi, kapasite) VALUES (%s, NULL, 5)', v_sube),
        '23502', 'salon adi bos');
    PERFORM pg_temp.hb(format('INSERT INTO Calisma_Salonlari (sube_id, salon_adi, kapasite) VALUES (%s, %L, NULL)', v_sube, v_ad || 'c'),
        '23502', 'salon kapasite bos');
    PERFORM pg_temp.hb(format('INSERT INTO Calisma_Salonlari (sube_id, salon_adi, kapasite) VALUES (%s, %L, 5)', v_yok, v_ad || 'd'),
        '23503', 'salon olmayan sube');
    PERFORM pg_temp.hb(format('DELETE FROM Calisma_Salonlari WHERE salon_id = %s', v_salon),
        '23503', 'masali salon silinemez');

    -- ---------- Masalar ----------
    PERFORM pg_temp.hb(format('INSERT INTO Masalar (salon_id, masa_numarasi, koltuk_sayisi) VALUES (%s, %L, 0)', v_salon, 'N2'),
        '23514', 'masa koltuk sayisi 0');
    PERFORM pg_temp.hb(format('INSERT INTO Masalar (salon_id, masa_numarasi, durum) VALUES (%s, %L, %L)', v_salon, 'N3', 'Kırık'),
        '23514', 'masa durum gecersiz');
    PERFORM pg_temp.hb(format('INSERT INTO Masalar (salon_id, masa_numarasi) VALUES (%s, %L)', v_salon, 'N1'),
        '23505', 'masa numarasi tekrar');
    PERFORM pg_temp.hb(format('INSERT INTO Masalar (salon_id, masa_numarasi) VALUES (%s, NULL)', v_salon),
        '23502', 'masa numarasi bos');
    PERFORM pg_temp.hb(format('INSERT INTO Masalar (salon_id, masa_numarasi) VALUES (%s, %L)', v_yok, 'N4'),
        '23503', 'masa olmayan salon');

    -- ---------- Masa_Rezervasyonlari ----------
    PERFORM pg_temp.hb(format('INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati) VALUES (%s, %s, %L::timestamp, %L::timestamp)',
        v_uye, v_masa, v_t1 + INTERVAL '5 hours', v_t1 + INTERVAL '5 hours'),
        '23514', 'rezervasyon bitis = baslangic');
    PERFORM pg_temp.hb(format('INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati, durum) VALUES (%s, %s, %L::timestamp, %L::timestamp, %L)',
        v_uye, v_masa, v_t1 + INTERVAL '5 hours', v_t1 + INTERVAL '6 hours', 'Bilinmiyor'),
        '23514', 'rezervasyon durum gecersiz');
    PERFORM pg_temp.hb(format('INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati, durum) VALUES (%s, %s, %L::timestamp, %L::timestamp, %L)',
        v_uye, v_masa, v_t1 + INTERVAL '5 hours', v_t1 + INTERVAL '6 hours', 'Giriş Yapıldı'),
        '23514', 'giris yapildi ama giris zamani bos');
    PERFORM pg_temp.hb(format('INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati) VALUES (%s, %s, %L::timestamp, %L::timestamp)',
        v_uye, v_masa, v_t1 + INTERVAL '30 minutes', v_t1 + INTERVAL '90 minutes'),
        '23P01', 'masa cakisma (ayni masa, cakisan saat)');
    PERFORM pg_temp.hb(format('INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati) VALUES (%s, %s, NULL, %L::timestamp)',
        v_uye, v_masa, v_t1 + INTERVAL '6 hours'),
        '23502', 'rezervasyon baslangic bos');
    PERFORM pg_temp.hb(format('INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati) VALUES (%s, %s, %L::timestamp, %L::timestamp)',
        v_yok, v_masa, v_t1 + INTERVAL '7 hours', v_t1 + INTERVAL '8 hours'),
        '23503', 'rezervasyon olmayan uye');
    PERFORM pg_temp.hb(format('INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati) VALUES (%s, %s, %L::timestamp, %L::timestamp)',
        v_uye, v_yok, v_t1 + INTERVAL '7 hours', v_t1 + INTERVAL '8 hours'),
        '23503', 'rezervasyon olmayan masa');
    PERFORM pg_temp.hb(format('DELETE FROM Masalar WHERE masa_id = %s', v_masa),
        '23503', 'rezervasyonlu masa silinemez');
    PERFORM pg_temp.hb(format('DELETE FROM Uyeler WHERE uye_id = %s', v_uye),
        '23503', 'rezervasyonlu uye silinemez');

    -- ---------- Etkinlikler ----------
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlikler (sube_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani, kontenjan) VALUES (%s, %s, %L, %L::timestamp, %L::timestamp, 0)',
        v_sube, v_personel, v_ad || 'e1', v_t1 + INTERVAL '1 day', v_t1 + INTERVAL '1 day 1 hour'),
        '23514', 'etkinlik kontenjan 0');
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlikler (sube_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani, durum) VALUES (%s, %s, %L, %L::timestamp, %L::timestamp, %L)',
        v_sube, v_personel, v_ad || 'e2', v_t1 + INTERVAL '1 day', v_t1 + INTERVAL '1 day 1 hour', 'Bekliyor'),
        '23514', 'etkinlik durum gecersiz');
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlikler (sube_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani) VALUES (%s, %s, NULL, %L::timestamp, %L::timestamp)',
        v_sube, v_personel, v_t1 + INTERVAL '1 day', v_t1 + INTERVAL '1 day 1 hour'),
        '23502', 'etkinlik baslik bos');
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlikler (sube_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani) VALUES (%s, %s, %L, %L::timestamp, %L::timestamp)',
        v_yok, v_personel, v_ad || 'e3', v_t1 + INTERVAL '1 day', v_t1 + INTERVAL '1 day 1 hour'),
        '23503', 'etkinlik olmayan sube');
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlikler (sube_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani) VALUES (%s, %s, %L, %L::timestamp, %L::timestamp)',
        v_sube, v_yok, v_ad || 'e4', v_t1 + INTERVAL '1 day', v_t1 + INTERVAL '1 day 1 hour'),
        '23503', 'etkinlik olmayan personel');

    -- ---------- Etkinlik_Katilimcilari ----------
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlik_Katilimcilari (etkinlik_id, uye_id) VALUES (%s, %s)', v_etkinlik, v_uye),
        '23505', 'ayni uye ayni etkinlige iki kez');
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlik_Katilimcilari (etkinlik_id, uye_id, durum) VALUES (%s, %s, %L)', v_etkinlik, v_uye, 'Bekliyor'),
        '23514', 'katilim durum gecersiz');
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlik_Katilimcilari (etkinlik_id, uye_id) VALUES (%s, %s)', v_etkinlik, v_yok),
        '23503', 'katilim olmayan uye');
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlik_Katilimcilari (etkinlik_id, uye_id) VALUES (%s, %s)', v_yok, v_uye),
        'P0001', 'katilim olmayan etkinlik');

    -- ---------- Okuma_Istatistikleri ----------
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay) VALUES (%s, %s, 0)', v_uye, v_yil + 1),
        '23514', 'istatistik ay = 0');
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay) VALUES (%s, %s, 13)', v_uye, v_yil + 1),
        '23514', 'istatistik ay = 13');
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay) VALUES (%s, 0, 1)', v_uye),
        '23514', 'istatistik yil = 0');
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay, zamaninda_iade_sayisi) VALUES (%s, %s, 2, -1)', v_uye, v_yil + 1),
        '23514', 'negatif zamaninda iade sayisi');
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay, geciken_iade_sayisi) VALUES (%s, %s, 3, -1)', v_uye, v_yil + 1),
        '23514', 'negatif geciken iade sayisi');
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay, masa_kullanim_saati) VALUES (%s, %s, 4, -1)', v_uye, v_yil + 1),
        '23514', 'negatif masa kullanim saati');
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay, etkinlik_katilim_sayisi) VALUES (%s, %s, 5, -1)', v_uye, v_yil + 1),
        '23514', 'negatif etkinlik katilim sayisi');
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay) VALUES (%s, %s, 1)', v_uye, v_yil),
        '23505', 'ayni uye ayni ay ikinci istatistik');
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay) VALUES (NULL, %s, 6)', v_yil + 1),
        '23502', 'istatistik uye bos');
    PERFORM pg_temp.hb(format('INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay) VALUES (%s, %s, 7)', v_yok, v_yil + 1),
        '23503', 'istatistik olmayan uye');
    PERFORM pg_temp.hb(format('DELETE FROM Okuma_Istatistikleri WHERE istatistik_id = %s', v_ist),
        '23503', 'odullu istatistik silinemez');

    -- ---------- Ayin_Odulleri ----------
    PERFORM pg_temp.hb(format('INSERT INTO Ayin_Odulleri (istatistik_id, odul_turu, verilme_tarihi) VALUES (%s, %L, CURRENT_DATE)', v_ist, 'Ayın Okuru'),
        '23505', 'ayni odul ikinci kez');
    PERFORM pg_temp.hb(format('INSERT INTO Ayin_Odulleri (istatistik_id, odul_turu, verilme_tarihi) VALUES (%s, %L, CURRENT_DATE)', v_yok, 'Ayın Okuru'),
        '23503', 'odul olmayan istatistik');
    PERFORM pg_temp.hb(format('INSERT INTO Ayin_Odulleri (istatistik_id, odul_turu, verilme_tarihi) VALUES (%s, %L, NULL)', v_ist, 'En Düzenli Üye'),
        '23502', 'odul tarihi bos');

    RAISE NOTICE 'TUM MODUL 4 NEGATIF TABLO KISITLARI TESTI GECTI';
END;
$$;

ROLLBACK;
