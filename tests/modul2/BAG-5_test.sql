-- BAG-5 testleri: Modül 2 DDL (7 tablo, bileşik FK, benzersizlik kuralları)
-- Çalıştırma: psql -d bagdat_test -v ON_ERROR_STOP=1 -q -f tests/modul2/BAG-5_test.sql
BEGIN;

DO $$
DECLARE
    v_tablo_sayisi INTEGER;
    v_sube_a INTEGER; v_sube_b INTEGER;
    v_raf_a  INTEGER; v_raf_b  INTEGER;
    v_yayinevi INTEGER; v_kategori INTEGER; v_kitap INTEGER; v_yazar INTEGER;
BEGIN
    -- Test 1: 7 tablo oluşmuş olmalı
    SELECT count(*) INTO v_tablo_sayisi
      FROM information_schema.tables
     WHERE table_schema = 'public'
       AND table_name IN ('yayinevleri','kategoriler','yazarlar','kitaplar',
                          'kitap_yazar','raflar','kitap_kopyalari');
    IF v_tablo_sayisi <> 7 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: 7 tablo bekleniyordu, bulunan: %', v_tablo_sayisi;
    END IF;
    RAISE NOTICE 'OK: 7 tablo mevcut';

    -- Test verisi (işlem sonunda ROLLBACK ile silinir)
    INSERT INTO Subeler (sube_adi) VALUES ('TEST_SUBE_A') RETURNING sube_id INTO v_sube_a;
    INSERT INTO Subeler (sube_adi) VALUES ('TEST_SUBE_B') RETURNING sube_id INTO v_sube_b;
    INSERT INTO Raflar (sube_id, raf_kodu) VALUES (v_sube_a, 'TEST-A1') RETURNING raf_id INTO v_raf_a;
    INSERT INTO Raflar (sube_id, raf_kodu) VALUES (v_sube_b, 'TEST-B1') RETURNING raf_id INTO v_raf_b;
    INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('TEST_YAYINEVI') RETURNING yayinevi_id INTO v_yayinevi;
    INSERT INTO Kategoriler (kategori_adi) VALUES ('TEST_KATEGORI') RETURNING kategori_id INTO v_kategori;
    INSERT INTO Yazarlar (ad, soyad) VALUES ('Test', 'Yazar') RETURNING yazar_id INTO v_yazar;
    INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi, isbn)
         VALUES (v_yayinevi, v_kategori, 'Test Kitabı', '978-0-00-000000-1') RETURNING kitap_id INTO v_kitap;

    -- Olumlu test: nüsha kendi şubesindeki rafa atanabilmeli
    INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, raf_id, barkod)
         VALUES (v_kitap, v_sube_a, v_raf_a, 'TEST-BARKOD-1');
    RAISE NOTICE 'OK: aynı şubedeki rafa nüsha atandı';

    -- Olumsuz test: başka şubeye ait rafa atama reddedilmeli (bileşik FK)
    BEGIN
        INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, raf_id, barkod)
             VALUES (v_kitap, v_sube_a, v_raf_b, 'TEST-BARKOD-2');
        RAISE EXCEPTION 'TEST BASARISIZ: farklı şubenin rafı kabul edildi';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE 'OK: farklı şubenin rafı reddedildi (bileşik FK)';
    END;

    -- Olumlu + olumsuz: kitap-yazar çifti
    INSERT INTO Kitap_Yazar (kitap_id, yazar_id) VALUES (v_kitap, v_yazar);
    BEGIN
        INSERT INTO Kitap_Yazar (kitap_id, yazar_id) VALUES (v_kitap, v_yazar);
        RAISE EXCEPTION 'TEST BASARISIZ: aynı kitap-yazar çifti ikinci kez eklendi';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'OK: tekrarlı kitap-yazar çifti reddedildi';
    END;

    -- Olumsuz test: aynı ISBN ile ikinci kitap
    BEGIN
        INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi, isbn)
             VALUES (v_yayinevi, v_kategori, 'Başka Kitap', '978-0-00-000000-1');
        RAISE EXCEPTION 'TEST BASARISIZ: aynı ISBN ikinci kez kabul edildi';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'OK: tekrarlı ISBN reddedildi';
    END;

    -- Ek olumsuz testler: CHECK kısıtları
    BEGIN
        INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi, sayfa_sayisi)
             VALUES (v_yayinevi, v_kategori, 'Sayfasız', 0);
        RAISE EXCEPTION 'TEST BASARISIZ: sayfa_sayisi = 0 kabul edildi';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: geçersiz sayfa sayısı reddedildi';
    END;
    BEGIN
        INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi, basim_yili)
             VALUES (v_yayinevi, v_kategori, 'Eski', 1200);
        RAISE EXCEPTION 'TEST BASARISIZ: basim_yili = 1200 kabul edildi';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: geçersiz basım yılı reddedildi';
    END;
END $$;

ROLLBACK;
