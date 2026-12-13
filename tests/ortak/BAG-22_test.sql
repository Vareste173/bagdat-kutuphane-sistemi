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
