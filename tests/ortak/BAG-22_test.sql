-- BAG-22 testleri: roller ve yetkiler (install.sql sonrası, süper kullanıcı ile)
-- Modül 3/4 kurulu değilse onlara ait kontroller NOTICE ile atlanır; kuruluysa katı kontrol edilir.
BEGIN;
DO $$
DECLARE
    v INTEGER; r RECORD; p TEXT;
    m3 BOOLEAN := to_regclass('public.odunc_islemleri') IS NOT NULL;
    m4 BOOLEAN := to_regclass('public.masa_rezervasyonlari') IS NOT NULL;
BEGIN
    SELECT count(*) INTO v FROM pg_roles WHERE rolname IN ('uye_rol','personel_rol','yonetici_rol');
    IF v <> 3 THEN RAISE EXCEPTION 'TEST BASARISIZ: 3 rol bekleniyordu, bulunan %', v; END IF;
    RAISE NOTICE 'OK: üç rol mevcut';

    -- uye_rol katalogu okuyabilir ama yazamaz
    IF NOT has_table_privilege('uye_rol', 'kitaplar', 'SELECT') THEN RAISE EXCEPTION 'TEST BASARISIZ: uye_rol kitapları okuyamıyor'; END IF;
    IF has_table_privilege('uye_rol', 'kitaplar', 'INSERT') OR has_table_privilege('uye_rol', 'kitaplar', 'UPDATE') THEN
        RAISE EXCEPTION 'TEST BASARISIZ: uye_rol kitaplara yazabiliyor';
    END IF;
    RAISE NOTICE 'OK: uye_rol katalogu yalnızca okuyabiliyor';

    -- Şifre hash'i uye_rol ve personel_rol'e kapalı
    IF has_column_privilege('personel_rol', 'uyeler', 'sifre_hash', 'SELECT') OR has_column_privilege('uye_rol', 'uyeler', 'sifre_hash', 'SELECT') THEN
        RAISE EXCEPTION 'TEST BASARISIZ: sifre_hash okunabiliyor';
    END IF;
    RAISE NOTICE 'OK: sifre_hash sütunu kapalı';

    -- yonetici_rol Uyelik_Tipleri güncelleyebilir; denetim kaydını değiştiremez
    IF NOT has_table_privilege('yonetici_rol', 'uyelik_tipleri', 'UPDATE') THEN
        RAISE EXCEPTION 'TEST BASARISIZ: yonetici_rol Uyelik_Tipleri güncelleyemiyor';
    END IF;
    IF has_table_privilege('yonetici_rol', 'denetim_loglari', 'DELETE') OR has_table_privilege('yonetici_rol', 'denetim_loglari', 'UPDATE') THEN
        RAISE EXCEPTION 'TEST BASARISIZ: yonetici_rol denetim kaydını değiştirebiliyor';
    END IF;
    IF has_table_privilege('personel_rol', 'denetim_loglari', 'SELECT') THEN
        RAISE EXCEPTION 'TEST BASARISIZ: personel_rol denetim kaydını okuyabiliyor';
    END IF;
    RAISE NOTICE 'OK: yonetici_rol ve denetim kaydı yetkileri doğru';

    IF m3 THEN
        -- uye_rol ile Odunc_Islemleri üzerinde DELETE denemesi permission denied vermeli
        BEGIN
            SET LOCAL ROLE uye_rol;
            DELETE FROM Odunc_Islemleri;
            RESET ROLE;
            RAISE EXCEPTION 'TEST BASARISIZ: uye_rol DELETE yapabildi';
        EXCEPTION WHEN insufficient_privilege THEN
            RESET ROLE;
            RAISE NOTICE 'OK: uye_rol Odunc_Islemleri üzerinde DELETE yapamıyor';
        END;

        -- personel_rol dolaşım yordamlarını çalıştırabiliyor, silemiyor; uye_rol çalıştıramıyor
        FOREACH p IN ARRAY ARRAY['sp_odunc_ver','sp_iade_al','sp_sure_uzat'] LOOP
            SELECT count(*) INTO v FROM pg_proc WHERE proname = p AND prokind = 'f';
            IF v = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: % yordamı bulunamadı', p; END IF;
            FOR r IN SELECT oid FROM pg_proc WHERE proname = p AND prokind = 'f' LOOP
                IF NOT has_function_privilege('personel_rol', r.oid, 'EXECUTE') THEN
                    RAISE EXCEPTION 'TEST BASARISIZ: personel_rol % çalıştıramıyor', p;
                END IF;
                IF has_function_privilege('uye_rol', r.oid, 'EXECUTE') THEN
                    RAISE EXCEPTION 'TEST BASARISIZ: uye_rol % çalıştırabiliyor', p;
                END IF;
            END LOOP;
        END LOOP;
        IF has_table_privilege('personel_rol', 'odunc_islemleri', 'DELETE') THEN
            RAISE EXCEPTION 'TEST BASARISIZ: personel_rol ödünç kaydı silebiliyor';
        END IF;
        RAISE NOTICE 'OK: personel_rol ödünç/iade/uzatma yordamlarını çalıştırabiliyor, silme yetkisi yok';
    ELSE
        RAISE NOTICE 'ATLANDI: Modül 3 kurulu değil (ödünç yetkileri test edilmedi)';
    END IF;

    IF m4 THEN
        -- Satır düzeyi güvenlik: tanımsız üye numarasıyla uye_rol hiçbir masa rezervasyonunu göremez
        SET LOCAL ROLE uye_rol;
        PERFORM set_config('bagdat.uye_id', '-1', true);
        SELECT count(*) INTO v FROM Masa_Rezervasyonlari;
        RESET ROLE;
        IF v <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: uye_rol başkasının masa rezervasyonlarını görüyor (%)', v; END IF;
        RAISE NOTICE 'OK: uye_rol yalnızca kendi rezervasyonlarını görüyor';
    ELSE
        RAISE NOTICE 'ATLANDI: Modül 4 kurulu değil (RLS test edilmedi)';
    END IF;
END $$;
ROLLBACK;

BEGIN;
DO $$
DECLARE
    u1 INTEGER; u2 INTEGER; v_masa INTEGER; v_etk INTEGER; reddedildi BOOLEAN := false;
BEGIN
    SELECT min(uye_id), max(uye_id) INTO u1, u2 FROM Uyeler
     WHERE durum = 'Aktif' AND (uyelik_bitis_tarihi IS NULL OR uyelik_bitis_tarihi >= CURRENT_DATE);
    SELECT min(masa_id) INTO v_masa FROM Masalar WHERE durum = 'Aktif';
    SELECT min(etkinlik_id) INTO v_etk FROM Etkinlikler WHERE durum = 'Planlandı';
    ASSERT u1 <> u2 AND v_masa IS NOT NULL AND v_etk IS NOT NULL, 'örnek veri eksik';
    DELETE FROM Etkinlik_Katilimcilari WHERE etkinlik_id = v_etk;
    UPDATE Etkinlikler SET kontenjan = 1 WHERE etkinlik_id = v_etk;

    SET LOCAL ROLE uye_rol;
    PERFORM set_config('bagdat.uye_id', u1::text, true);
    PERFORM sp_uye_masa_rezerve_et(v_masa, (CURRENT_DATE + 400) + TIME '10:00', (CURRENT_DATE + 400) + TIME '11:00');
    PERFORM sp_uye_etkinlige_kayit(v_etk);
    PERFORM set_config('bagdat.uye_id', u2::text, true);
    BEGIN
        PERFORM sp_uye_etkinlige_kayit(v_etk);
    EXCEPTION WHEN raise_exception THEN
        reddedildi := true;
    END;
    RESET ROLE;
    ASSERT reddedildi, 'dolu etkinliğe kayıt alındı';
    RAISE NOTICE 'OK: üye işlemleri çalışıyor, kontenjan korunuyor';
END $$;
ROLLBACK;

BEGIN;
DO $$
DECLARE
    v_uye INTEGER; v_kopya INTEGER; v_kitap INTEGER; v_per INTEGER; v_odunc INTEGER;
    engellendi BOOLEAN := false;
BEGIN
    SELECT min(u.uye_id) INTO v_uye FROM Uyeler u
      JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.durum = 'Aktif' AND t.max_uzatma_sayisi > 0
       AND (u.uyelik_bitis_tarihi IS NULL OR u.uyelik_bitis_tarihi >= CURRENT_DATE)
       AND NOT EXISTS (SELECT 1 FROM Odunc_Islemleri o WHERE o.uye_id = u.uye_id);
    SELECT k.kopya_id, k.kitap_id INTO v_kopya, v_kitap FROM Kitap_Kopyalari k
     WHERE k.durum = 'Rafta'
       AND NOT EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari r WHERE r.kitap_id = k.kitap_id)
     ORDER BY k.kopya_id LIMIT 1;
    SELECT min(personel_id) INTO v_per FROM Personel;
    ASSERT v_uye IS NOT NULL AND v_kopya IS NOT NULL, 'örnek veri eksik';

    SET LOCAL ROLE personel_rol;
    v_odunc := sp_odunc_ver(v_uye, v_kopya, v_per);
    PERFORM sp_sure_uzat(v_odunc);

    SET LOCAL ROLE uye_rol;
    PERFORM set_config('bagdat.uye_id', v_uye::text, true);
    BEGIN
        INSERT INTO Kitap_Rezervasyonlari (uye_id, kitap_id, durum) VALUES (v_uye, v_kitap, 'Hazır');
    EXCEPTION WHEN insufficient_privilege THEN
        engellendi := true;
    END;
    RESET ROLE;
    ASSERT engellendi, 'üye Hazır rezervasyon açabildi';
    RAISE NOTICE 'OK: personel odunc veriyor, sahte rezervasyon engellendi';
END $$;
ROLLBACK;
