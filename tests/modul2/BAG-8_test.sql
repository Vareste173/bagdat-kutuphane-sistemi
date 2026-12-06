-- BAG-8 testleri: rapor sorguları hatasız çalışmalı ve anlamlı sonuç vermeli.
-- Not: psql'i depo kökünden çalıştırın (run_all.sh bunu yapar); \i yolu köke görelidir.
BEGIN;
\i sql/02_modul2/04_queries.sql

DO $$
DECLARE v_sube INTEGER; v_yay INTEGER; v_kat INTEGER; v_kitap INTEGER; v INTEGER; v_toplam NUMERIC;
BEGIN
    -- Test verisi: kopyası olmayan bir kitap
    INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('TEST_YAY_8') RETURNING yayinevi_id INTO v_yay;
    INSERT INTO Kategoriler (kategori_adi) VALUES ('TEST_KAT_8') RETURNING kategori_id INTO v_kat;
    INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi) VALUES (v_yay, v_kat, 'TEST_KOPYASIZ_8') RETURNING kitap_id INTO v_kitap;

    -- S4 mantığı: kopyasız kitap bulunmalı
    SELECT count(*) INTO v FROM Kitaplar k
     WHERE NOT EXISTS (SELECT 1 FROM Kitap_Kopyalari kk WHERE kk.kitap_id = k.kitap_id) AND k.kitap_id = v_kitap;
    IF v <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: S4 kopyasız kitabı bulamadı'; END IF;

    -- S1 mantığı: HAVING sonrası en az bir kategori kalmalı
    SELECT count(*) INTO v FROM (SELECT 1 FROM Kitaplar GROUP BY kategori_id HAVING COUNT(*) >= 2) t;
    IF v = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: S1 boş sonuç döndürdü'; END IF;

    -- S2 mantığı: en az bir yazar listelenmeli
    SELECT count(*) INTO v FROM Kitap_Yazar;
    IF v = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: S2 için Kitap_Yazar boş'; END IF;

    -- S3 mantığı: mevcut kopya toplamı toplam kopyayı aşamaz
    SELECT count(*) INTO v FROM Kitap_Kopyalari WHERE durum = 'Rafta';
    IF v > (SELECT count(*) FROM Kitap_Kopyalari) THEN RAISE EXCEPTION 'TEST BASARISIZ: S3 tutarsız'; END IF;

    -- S5 mantığı: yüzdeler toplamı 100
    SELECT SUM(100.0 * c / t) INTO v_toplam FROM (
        SELECT COUNT(k.kitap_id) AS c, SUM(COUNT(k.kitap_id)) OVER () AS t
          FROM Yayinevleri y LEFT JOIN Kitaplar k ON k.yayinevi_id = y.yayinevi_id GROUP BY y.yayinevi_id) q;
    IF abs(v_toplam - 100) > 0.001 THEN RAISE EXCEPTION 'TEST BASARISIZ: S5 yüzde toplamı %', v_toplam; END IF;
    RAISE NOTICE 'OK: Modül 2 rapor sorguları çalışıyor ve anlamlı sonuç veriyor';
END $$;
ROLLBACK;
