-- =====================================================================
-- BAG-25 testleri (ORTAK DOSYA): her alt görev sahibi kendi bölümünü SONA ekler.
-- Her bölüm kendi BEGIN ... ROLLBACK bloğunda çalışır; birbirini etkilemez.
-- =====================================================================

-- ===== Modül 2 testleri (v_envanter_ozet) =====
BEGIN;
DO $$
DECLARE
    v_a INTEGER; v_b INTEGER; v_yay INTEGER; v_kat INTEGER; v_kitap INTEGER;
    r RECORD; n BIGINT; beklenen BIGINT; toplam_view BIGINT; toplam_gercek BIGINT;
BEGIN
    -- Örnek veriyle tutarlılık: satır sayısı = farklı (kitap, şube) çifti sayısı; nüsha toplamı = tüm nüshalar
    SELECT count(*) INTO n FROM v_envanter_ozet;
    SELECT count(*) INTO beklenen FROM (SELECT DISTINCT kitap_id, sube_id FROM Kitap_Kopyalari) t;
    IF n <> beklenen THEN RAISE EXCEPTION 'TEST BASARISIZ: v_envanter_ozet % satır, % bekleniyordu', n, beklenen; END IF;
    SELECT COALESCE(SUM(toplam_nusha), 0) INTO toplam_view FROM v_envanter_ozet;
    SELECT count(*) INTO toplam_gercek FROM Kitap_Kopyalari;
    IF toplam_view <> toplam_gercek THEN
        RAISE EXCEPTION 'TEST BASARISIZ: nüsha toplamı % ama Kitap_Kopyalari % satır', toplam_view, toplam_gercek;
    END IF;
    RAISE NOTICE 'OK: v_envanter_ozet örnek veriyle tutarlı (% satır)', n;

    -- Bilinen veri: A şubesinde 3 nüsha (2 Rafta, 1 Ödünçte), B şubesinde 1 nüsha (Hasarlı)
    INSERT INTO Subeler (sube_adi) VALUES ('TEST_SUBE_25A') RETURNING sube_id INTO v_a;
    INSERT INTO Subeler (sube_adi) VALUES ('TEST_SUBE_25B') RETURNING sube_id INTO v_b;
    INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('TEST_YAY_25') RETURNING yayinevi_id INTO v_yay;
    INSERT INTO Kategoriler (kategori_adi) VALUES ('TEST_KAT_25') RETURNING kategori_id INTO v_kat;
    INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi) VALUES (v_yay, v_kat, 'TEST_KITAP_25') RETURNING kitap_id INTO v_kitap;
    INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum) VALUES
        (v_kitap, v_a, 'T25-A1', 'Rafta'),
        (v_kitap, v_a, 'T25-A2', 'Rafta'),
        (v_kitap, v_a, 'T25-A3', 'Ödünçte'),
        (v_kitap, v_b, 'T25-B1', 'Hasarlı');

    SELECT toplam_nusha, rafta_nusha, oduncte_nusha, diger_nusha INTO r
      FROM v_envanter_ozet WHERE kitap_id = v_kitap AND sube_id = v_a;
    IF r.toplam_nusha <> 3 OR r.rafta_nusha <> 2 OR r.oduncte_nusha <> 1 OR r.diger_nusha <> 0 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: A şubesi beklenen (3,2,1,0), bulunan (%,%,%,%)', r.toplam_nusha, r.rafta_nusha, r.oduncte_nusha, r.diger_nusha;
    END IF;
    SELECT toplam_nusha, rafta_nusha, oduncte_nusha, diger_nusha INTO r
      FROM v_envanter_ozet WHERE kitap_id = v_kitap AND sube_id = v_b;
    IF r.toplam_nusha <> 1 OR r.rafta_nusha <> 0 OR r.oduncte_nusha <> 0 OR r.diger_nusha <> 1 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: B şubesi beklenen (1,0,0,1), bulunan (%,%,%,%)', r.toplam_nusha, r.rafta_nusha, r.oduncte_nusha, r.diger_nusha;
    END IF;
    SELECT count(*) INTO n FROM v_envanter_ozet WHERE kitap_id = v_kitap;
    IF n <> 2 THEN RAISE EXCEPTION 'TEST BASARISIZ: test kitabı için 2 satır bekleniyordu, bulunan %', n; END IF;
    RAISE NOTICE 'OK: v_envanter_ozet bilinen veride doğru sayıları ve 2 şube satırını veriyor';

    -- Boş veri: tüm nüshalar silinse bile görünüm hata vermez, 0 satır döner (işlem sonunda geri alınır)
    TRUNCATE Kitap_Kopyalari CASCADE;
    SELECT count(*) INTO n FROM v_envanter_ozet;
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: boş veride % satır döndü', n; END IF;
    RAISE NOTICE 'OK: v_envanter_ozet boş veride hata vermiyor (0 satır)';
END $$;
ROLLBACK;
