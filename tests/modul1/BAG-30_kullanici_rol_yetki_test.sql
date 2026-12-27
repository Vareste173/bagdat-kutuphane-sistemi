-- =====================================================================
-- BAG-30 | Kullanıcı / Rol / Yetki yapısı testleri (olumlu ve olumsuz)
-- Kapsam: Kullanicilar, Roller, Yetkiler, Rol_Yetkileri, Uyeler/Personel/Yazarlar görünümleri,
--         v_kullanici_yetkileri ve çocuk tablolardaki rol kontrolü (fn_rol_kontrol).
-- Çalıştırma (depo kökünden): psql -d bagdat_test -v ON_ERROR_STOP=1 -f tests/modul1/BAG-30_kullanici_rol_yetki_test.sql
-- Tek işlemde çalışır, sonunda ROLLBACK yapılır.
-- =====================================================================
\set ON_ERROR_STOP on
BEGIN;

CREATE OR REPLACE FUNCTION pg_temp.hb(p_sql TEXT, p_sqlstate TEXT, p_aciklama TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE v_sqlstate TEXT; v_mesaj TEXT;
BEGIN
    BEGIN
        EXECUTE p_sql;
    EXCEPTION WHEN OTHERS THEN
        v_sqlstate := SQLSTATE; v_mesaj := SQLERRM;
    END;
    IF v_sqlstate IS NULL THEN
        RAISE EXCEPTION 'TEST BASARISIZ: % hata vermeden tamamlandı', p_aciklama;
    END IF;
    IF v_sqlstate <> p_sqlstate THEN
        RAISE EXCEPTION 'TEST BASARISIZ: % için SQLSTATE % bekleniyordu; gelen %: %', p_aciklama, p_sqlstate, v_sqlstate, v_mesaj;
    END IF;
    RAISE NOTICE 'OK: % (%)', p_aciklama, v_sqlstate;
END $$;

DO $$
DECLARE
    v_ad TEXT := 'ROL4-' || txid_current();
    v_tip INTEGER; v_sube INTEGER; v_rol_uye INTEGER; v_rol_personel INTEGER; v_rol_yazar INTEGER;
    v_uye INTEGER; v_per INTEGER; v_yazar INTEGER;
    v_kitap INTEGER; v_kopya INTEGER; v_masa INTEGER;
    v_yok INTEGER := 2147483647;
    n INTEGER; r INTEGER;
BEGIN
    SELECT uyelik_tipi_id INTO STRICT v_tip FROM Uyelik_Tipleri ORDER BY uyelik_tipi_id LIMIT 1;
    SELECT sube_id INTO STRICT v_sube FROM Subeler ORDER BY sube_id LIMIT 1;
    SELECT rol_id INTO STRICT v_rol_uye FROM Roller WHERE rol_adi = 'Üye';
    SELECT rol_id INTO STRICT v_rol_personel FROM Roller WHERE rol_adi = 'Görevli';
    SELECT rol_id INTO STRICT v_rol_yazar FROM Roller WHERE rol_adi = 'Yazar';

    -- ---------- Olumlu: görünümler doğru role kayıt açar ----------
    INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
    VALUES (v_tip, 'Rol', 'Uye', v_ad || '-u@ornek.invalid', 'x') RETURNING uye_id INTO v_uye;
    INSERT INTO Personel (rol_id, sube_id, ad, soyad, eposta, sifre_hash)
    VALUES (v_rol_personel, v_sube, 'Rol', 'Personel', v_ad || '-p@ornek.invalid', 'x') RETURNING personel_id INTO v_per;
    INSERT INTO Yazarlar (ad, soyad) VALUES ('Rol', 'Yazar') RETURNING yazar_id INTO v_yazar;

    SELECT rol_id INTO r FROM Kullanicilar WHERE kullanici_id = v_uye;
    IF r <> v_rol_uye THEN RAISE EXCEPTION 'TEST BASARISIZ: Uyeler görünümüne eklenen kullanıcının rolü Üye (%) olmalı, bulunan %', v_rol_uye, r; END IF;
    SELECT rol_id INTO r FROM Kullanicilar WHERE kullanici_id = v_yazar;
    IF r <> v_rol_yazar THEN RAISE EXCEPTION 'TEST BASARISIZ: Yazarlar görünümüne eklenen kullanıcının rolü Yazar (%) olmalı, bulunan %', v_rol_yazar, r; END IF;
    RAISE NOTICE 'OK: Uyeler ve Yazarlar görünümüne eklenen kayıtlar varsayılan rolü alıyor';

    SELECT count(*) INTO n FROM Uyeler WHERE uye_id = v_uye;       IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: üye Uyeler görünümünde yok'; END IF;
    SELECT count(*) INTO n FROM Personel WHERE personel_id = v_per; IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: personel Personel görünümünde yok'; END IF;
    SELECT count(*) INTO n FROM Yazarlar WHERE yazar_id = v_yazar;  IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: yazar Yazarlar görünümünde yok'; END IF;
    SELECT count(*) INTO n FROM Personel WHERE personel_id IN (v_uye, v_yazar);
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: üye ya da yazar Personel görünümünde görünüyor'; END IF;
    SELECT count(*) INTO n FROM Uyeler WHERE uye_id IN (v_per, v_yazar);
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: personel ya da yazar Uyeler görünümünde görünüyor'; END IF;
    RAISE NOTICE 'OK: her kullanıcı yalnızca kendi türünün görünümünde görünüyor';

    -- ---------- Olumlu: rol -> yetki zinciri ----------
    SELECT count(*) INTO n FROM v_kullanici_yetkileri WHERE kullanici_id = v_uye AND yetki_adi = 'Read';
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: üye için Read yetkisi bekleniyordu'; END IF;
    SELECT count(*) INTO n FROM v_kullanici_yetkileri WHERE kullanici_id = v_uye AND yetki_adi IN ('Create', 'Update', 'Delete');
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: üyenin yalnızca Read yetkisi olmalı'; END IF;
    SELECT count(*) INTO n FROM Rol_Yetkileri ry JOIN Roller ro ON ro.rol_id = ry.rol_id WHERE ro.rol_adi = 'Yönetici';
    IF n <> 4 THEN RAISE EXCEPTION 'TEST BASARISIZ: Yönetici 4 yetkiye sahip olmalı, bulunan %', n; END IF;
    RAISE NOTICE 'OK: rol-yetki matrisi doğru (üye: Read; Yönetici: 4 yetki)';

    -- ---------- Yetkiler ----------
    PERFORM pg_temp.hb('INSERT INTO Yetkiler (yetki_adi) VALUES (''Read'')', '23505', 'yetki adi tekrar');
    PERFORM pg_temp.hb('INSERT INTO Yetkiler (yetki_adi) VALUES (NULL)', '23502', 'yetki adi bos');

    -- ---------- Rol_Yetkileri ----------
    PERFORM pg_temp.hb(format('INSERT INTO Rol_Yetkileri (rol_id, yetki_id) SELECT %s, yetki_id FROM Yetkiler WHERE yetki_adi = %L', v_rol_uye, 'Read'),
        '23505', 'ayni rol-yetki cifti ikinci kez');
    PERFORM pg_temp.hb(format('INSERT INTO Rol_Yetkileri (rol_id, yetki_id) SELECT %s, yetki_id FROM Yetkiler WHERE yetki_adi = %L', v_yok, 'Read'),
        '23503', 'rol-yetki olmayan rol');
    PERFORM pg_temp.hb(format('INSERT INTO Rol_Yetkileri (rol_id, yetki_id) VALUES (%s, %s)', v_rol_uye, v_yok),
        '23503', 'rol-yetki olmayan yetki');
    PERFORM pg_temp.hb(format('INSERT INTO Rol_Yetkileri (rol_id, yetki_id) SELECT NULL, yetki_id FROM Yetkiler WHERE yetki_adi = %L', 'Read'),
        '23502', 'rol-yetki rol bos');
    PERFORM pg_temp.hb(format('INSERT INTO Rol_Yetkileri (rol_id, yetki_id) VALUES (%s, NULL)', v_rol_uye),
        '23502', 'rol-yetki yetki bos');

    -- ---------- Roller ----------
    PERFORM pg_temp.hb(format('DELETE FROM Roller WHERE rol_id = %s', v_rol_uye), '23503', 'kullanicisi olan rol silinemez');

    -- ---------- Kullanicilar kısıtları ----------
    PERFORM pg_temp.hb(format('INSERT INTO Kullanicilar (rol_id, ad, soyad, uyelik_tipi_id, sifre_hash) VALUES (%s, %L, %L, %s, %L)', v_rol_uye, 'A', 'B', v_tip, 'x'),
        '23514', 'uye e-posta bos (hesap kisiti)');
    PERFORM pg_temp.hb(format('INSERT INTO Kullanicilar (rol_id, ad, soyad, uyelik_tipi_id, eposta) VALUES (%s, %L, %L, %s, %L)', v_rol_uye, 'A', 'B', v_tip, v_ad || '-1@ornek.invalid'),
        '23514', 'uye sifre ozeti bos (hesap kisiti)');
    PERFORM pg_temp.hb(format('INSERT INTO Kullanicilar (rol_id, ad, soyad, eposta, sifre_hash) VALUES (%s, %L, %L, %L, %L)', v_rol_uye, 'A', 'B', v_ad || '-2@ornek.invalid', 'x'),
        '23514', 'uye icin uyelik tipi bos');
    PERFORM pg_temp.hb(format('INSERT INTO Kullanicilar (rol_id, ad, soyad, eposta, sifre_hash) VALUES (%s, %L, %L, %L, %L)', v_rol_personel, 'A', 'B', v_ad || '-3@ornek.invalid', 'x'),
        '23514', 'personel icin sube bos');
    PERFORM pg_temp.hb(format('INSERT INTO Kullanicilar (rol_id, ad, soyad, eposta, sifre_hash, uyelik_tipi_id, durum) VALUES (%s, %L, %L, %L, %L, %s, %L)', v_rol_uye, 'A', 'B', v_ad || '-4@ornek.invalid', 'x', v_tip, 'İzinli'),
        '23514', 'uye durumu Izinli olamaz');
    PERFORM pg_temp.hb(format('INSERT INTO Kullanicilar (rol_id, ad, soyad, eposta, sifre_hash, sube_id, durum) VALUES (%s, %L, %L, %L, %L, %s, %L)', v_rol_personel, 'A', 'B', v_ad || '-5@ornek.invalid', 'x', v_sube, 'Askıda'),
        '23514', 'personel durumu Askida olamaz');
    PERFORM pg_temp.hb(format('INSERT INTO Yazarlar (ad, soyad, dogum_yili, olum_yili) VALUES (%L, %L, 1900, 1800)', 'A', 'B'),
        '23514', 'yazar olum yili dogum yilindan once');
    PERFORM pg_temp.hb(format('UPDATE Kullanicilar SET ust_personel_id = kullanici_id WHERE kullanici_id = %s', v_per),
        '23514', 'personel kendi ustu olamaz');
    PERFORM pg_temp.hb(format('INSERT INTO Kullanicilar (rol_id, ad, soyad, eposta, sifre_hash) VALUES (%s, %L, %L, %L, %L)', v_yok, 'A', 'B', v_ad || '-6@ornek.invalid', 'x'),
        '23503', 'kullanici olmayan rol');

    -- ---------- Rol kontrolü: çocuk tablolar yalnızca doğru türdeki kişiyi kabul eder (23514) ----------
    SELECT min(kitap_id) INTO v_kitap FROM Kitaplar;
    SELECT min(kopya_id) INTO v_kopya FROM Kitap_Kopyalari;
    SELECT min(masa_id) INTO v_masa FROM Masalar;

    PERFORM pg_temp.hb(format('INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi) VALUES (%s, %L, current_date)', v_per, 'ROL4-KART'),
        '23514', 'kart personele verilemez');
    PERFORM pg_temp.hb(format('INSERT INTO Bildirimler (uye_id, tur, mesaj) VALUES (%s, %L, %L)', v_yazar, 'Genel', 'x'),
        '23514', 'bildirim yazara gonderilemez');
    PERFORM pg_temp.hb(format('INSERT INTO Denetim_Loglari (personel_id, tablo_adi, islem_turu) VALUES (%s, %L, %L)', v_uye, 't', 'INSERT'),
        '23514', 'denetim kaydi uye adina yazilamaz');
    PERFORM pg_temp.hb(format('INSERT INTO Kitap_Yazar (kitap_id, yazar_id) VALUES (%s, %s)', v_kitap, v_uye),
        '23514', 'kitabin yazari uye olamaz');
    PERFORM pg_temp.hb(format('INSERT INTO Etkinlikler (sube_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani) VALUES (%s, %s, %L, %L::timestamp, %L::timestamp)',
        v_sube, v_uye, v_ad, TIMESTAMP '2098-03-01 10:00', TIMESTAMP '2098-03-01 11:00'),
        '23514', 'etkinligi uye olusturamaz');
    PERFORM pg_temp.hb(format('INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, son_teslim_tarihi) VALUES (%s, %s, %s, current_date + 14)', v_uye, v_kopya, v_uye),
        '23514', 'odunc veren personel uye olamaz');
    PERFORM pg_temp.hb(format('INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, son_teslim_tarihi) VALUES (%s, %s, %s, current_date + 14)', v_per, v_kopya, v_per),
        '23514', 'odunc alan uye personel olamaz');
    PERFORM pg_temp.hb(format('INSERT INTO Masa_Rezervasyonlari (uye_id, masa_id, baslangic_saati, bitis_saati) VALUES (%s, %s, %L::timestamp, %L::timestamp)',
        v_per, v_masa, TIMESTAMP '2098-03-02 10:00', TIMESTAMP '2098-03-02 11:00'),
        '23514', 'masa rezervasyonu personel adina yapilamaz');

    RAISE NOTICE 'TUM KULLANICI-ROL-YETKI TESTLERI GECTI';
END $$;

ROLLBACK;
