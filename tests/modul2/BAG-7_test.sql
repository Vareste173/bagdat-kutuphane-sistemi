-- BAG-7 testleri: nüsha durum kısıtı, v_kitap_arama, v_kategori_agaci
BEGIN;
DO $$
DECLARE
    v_sube INTEGER; v_raf INTEGER; v_yay INTEGER; v_k1 INTEGER; v_k2 INTEGER; v_k3 INTEGER;
    v_y1 INTEGER; v_y2 INTEGER; v_kitap INTEGER; v_kopyasiz INTEGER;
    v_yazarlar TEXT; v_mevcut BIGINT; v_seviyeler INTEGER[]; v_sat INTEGER;
BEGIN
    INSERT INTO Subeler (sube_adi) VALUES ('TEST_SUBE_7') RETURNING sube_id INTO v_sube;
    INSERT INTO Raflar (sube_id, raf_kodu) VALUES (v_sube, 'T7-1') RETURNING raf_id INTO v_raf;
    INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('TEST_YAY_7') RETURNING yayinevi_id INTO v_yay;
    INSERT INTO Kategoriler (kategori_adi) VALUES ('TEST_KAT_1') RETURNING kategori_id INTO v_k1;
    INSERT INTO Kategoriler (ust_kategori_id, kategori_adi) VALUES (v_k1, 'TEST_KAT_2') RETURNING kategori_id INTO v_k2;
    INSERT INTO Kategoriler (ust_kategori_id, kategori_adi) VALUES (v_k2, 'TEST_KAT_3') RETURNING kategori_id INTO v_k3;
    INSERT INTO Yazarlar (ad, soyad) VALUES ('Ikinci', 'Yazar') RETURNING yazar_id INTO v_y2;
    INSERT INTO Yazarlar (ad, soyad) VALUES ('Birinci', 'Yazar') RETURNING yazar_id INTO v_y1;
    INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi) VALUES (v_yay, v_k3, 'TEST_KITAP_7') RETURNING kitap_id INTO v_kitap;
    INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi) VALUES (v_yay, v_k3, 'TEST_KOPYASIZ_7') RETURNING kitap_id INTO v_kopyasiz;
    -- İkinci yazar önce eklendi; sıra numarası listeyi belirlemeli
    INSERT INTO Kitap_Yazar (kitap_id, yazar_id, yazar_sirasi) VALUES (v_kitap, v_y2, 2), (v_kitap, v_y1, 1);
    INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, raf_id, barkod, durum) VALUES
        (v_kitap, v_sube, v_raf, 'T7-B1', 'Rafta'),
        (v_kitap, v_sube, v_raf, 'T7-B2', 'Rafta'),
        (v_kitap, v_sube, v_raf, 'T7-B3', 'Ödünçte');

    -- Olumsuz test: geçersiz durum reddedilmeli
    BEGIN
        INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, raf_id, barkod, durum) VALUES (v_kitap, v_sube, v_raf, 'T7-X', 'Bilinmiyor');
        RAISE EXCEPTION 'TEST BASARISIZ: geçersiz durum değeri kabul edildi';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: geçersiz durum reddedildi';
    END;

    -- v_kitap_arama: doğru yazar listesi ve mevcut kopya sayısı (3 kopyadan 2'si Rafta)
    SELECT yazarlar, mevcut_kopya_sayisi INTO v_yazarlar, v_mevcut
      FROM v_kitap_arama WHERE kitap_id = v_kitap AND sube_id = v_sube;
    IF v_yazarlar IS DISTINCT FROM 'Birinci Yazar, Ikinci Yazar' THEN
        RAISE EXCEPTION 'TEST BASARISIZ: yazar listesi beklenenden farklı: %', v_yazarlar;
    END IF;
    IF v_mevcut <> 2 THEN RAISE EXCEPTION 'TEST BASARISIZ: mevcut kopya 2 olmalıydı, bulunan %', v_mevcut; END IF;
    RAISE NOTICE 'OK: v_kitap_arama yazar listesi ve mevcut kopya sayısı doğru';

    -- Kopyasız kitap 0 mevcut kopya ile görünmeli
    SELECT count(*) INTO v_sat FROM v_kitap_arama
     WHERE kitap_id = v_kopyasiz AND sube_id IS NULL AND mevcut_kopya_sayisi = 0;
    IF v_sat <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: kopyasız kitap görünümde doğru yer almıyor'; END IF;
    RAISE NOTICE 'OK: kopyasız kitap 0 mevcut kopya ile listeleniyor';

    -- v_kategori_agaci: kök ve alt kategoriler doğru sırada (seviye 1,2,3)
    SELECT array_agg(seviye ORDER BY sira_yolu) INTO v_seviyeler
      FROM v_kategori_agaci WHERE kategori_adi LIKE 'TEST_KAT_%';
    IF v_seviyeler IS DISTINCT FROM ARRAY[1,2,3] THEN
        RAISE EXCEPTION 'TEST BASARISIZ: kategori ağacı sırası yanlış: %', v_seviyeler;
    END IF;
    RAISE NOTICE 'OK: v_kategori_agaci kök ve alt kategorileri doğru sırada getiriyor';
END $$;
ROLLBACK;
