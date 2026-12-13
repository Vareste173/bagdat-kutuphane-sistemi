-- BAG-19 testleri: install.sql sonrası şema ve örnek veri bütünlüğü
BEGIN;
DO $$
DECLARE v INTEGER;
BEGIN
    SELECT count(*) INTO v FROM information_schema.tables
     WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
    IF v <> 28 THEN RAISE EXCEPTION 'TEST BASARISIZ: 28 tablo bekleniyordu, bulunan: %', v; END IF;
    RAISE NOTICE 'OK: 28 tablo mevcut';

    -- Her modülden temsilci tablolar var ve örnek veri yüklenmiş
    SELECT count(*) INTO v FROM Uyeler;          IF v = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: Uyeler boş'; END IF;
    SELECT count(*) INTO v FROM Kitaplar;        IF v = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: Kitaplar boş'; END IF;
    SELECT count(*) INTO v FROM Odunc_Islemleri; IF v = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: Odunc_Islemleri boş'; END IF;
    SELECT count(*) INTO v FROM Masalar;         IF v = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: Masalar boş'; END IF;
    RAISE NOTICE 'OK: dört modülde de örnek veri var';

    -- Modüller arası FK'lar çözümlenmiş: hiçbir yabancı anahtar kısıtı "geçerli değil" durumda değil
    SELECT count(*) INTO v FROM pg_constraint WHERE contype = 'f' AND NOT convalidated;
    IF v <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: doğrulanmamış yabancı anahtar sayısı = %', v; END IF;
    RAISE NOTICE 'OK: tüm yabancı anahtarlar doğrulanmış';
END $$;
ROLLBACK;
