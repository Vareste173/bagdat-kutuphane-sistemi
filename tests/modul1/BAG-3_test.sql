-- BAG-3 testleri. Kendi test kayıtlarını ekler, sonunda ROLLBACK yapar.
BEGIN;
DO $$
DECLARE
    v_rol int; v_sube int; v_per int; v_tip int; v_uye int;
BEGIN
    INSERT INTO Roller (rol_adi) VALUES ('TEST_ROL') RETURNING rol_id INTO v_rol;
    INSERT INTO Subeler (sube_adi) VALUES ('TEST_SUBE') RETURNING sube_id INTO v_sube;
    INSERT INTO Personel (rol_id, sube_id, ad, soyad, eposta, telefon, sifre_hash)
    VALUES (v_rol, v_sube, 'Test', 'Personel', 'p@test.invalid', '111', 'gizli')
    RETURNING personel_id INTO v_per;

    -- Telefon güncellemesi eski ve yeni değerle loglanmalı
    UPDATE Personel SET telefon = '222' WHERE personel_id = v_per;
    IF (SELECT COUNT(*) FROM Denetim_Loglari
        WHERE tablo_adi = 'personel' AND kayit_id = v_per AND islem_turu = 'UPDATE'
          AND eski_deger::jsonb ->> 'telefon' = '111'
          AND yeni_deger::jsonb ->> 'telefon' = '222') <> 1 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: guncelleme loglanmadi';
    END IF;
    RAISE NOTICE 'OK: guncelleme eski ve yeni degerle loglandi';

    -- Silme de loglanmalı
    DELETE FROM Personel WHERE personel_id = v_per;
    IF (SELECT COUNT(*) FROM Denetim_Loglari
        WHERE tablo_adi = 'personel' AND kayit_id = v_per AND islem_turu = 'DELETE') <> 1 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: silme loglanmadi';
    END IF;
    RAISE NOTICE 'OK: silme loglandi';

    INSERT INTO Uyelik_Tipleri (tip_adi, max_kitap_hakki, max_odunc_gun)
    VALUES ('TEST_TIP', 1, 1) RETURNING uyelik_tipi_id INTO v_tip;
    INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash)
    VALUES (v_tip, 'Test', 'Uye', 'u@test.invalid', 'x') RETURNING uye_id INTO v_uye;
    INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi)
    VALUES (v_uye, 'TEST-1', current_date);

    -- İkinci aktif kart reddedilmeli
    BEGIN
        INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi)
        VALUES (v_uye, 'TEST-2', current_date);
        RAISE EXCEPTION 'TEST BASARISIZ: ikinci aktif kart eklendi';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'OK: ikinci aktif kart reddedildi';
    END;

    -- Eski kart pasifleşince yeni aktif kart eklenebilmeli
    UPDATE Kutuphane_Kartlari SET durum = 'İptal' WHERE barkod_no = 'TEST-1';
    INSERT INTO Kutuphane_Kartlari (uye_id, barkod_no, verilme_tarihi)
    VALUES (v_uye, 'TEST-2', current_date);
    RAISE NOTICE 'OK: eski kart iptal edilince yeni kart eklendi';

    -- Log silinememeli
    BEGIN
        DELETE FROM Denetim_Loglari WHERE tablo_adi = 'personel' AND kayit_id = v_per;
        RAISE EXCEPTION 'TEST BASARISIZ: log silinebildi';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM LIKE 'TEST BASARISIZ%' THEN RAISE; END IF;
        RAISE NOTICE 'OK: log silinemedi';
    END;
END $$;
ROLLBACK;
