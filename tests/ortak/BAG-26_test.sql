-- =====================================================================
-- BAG-26 testleri (ORTAK DOSYA): her alt görev sahibi kendi bölümünü SONA ekler.
-- 1) Duman testi: sql/97_cross_queries.sql tamamı hatasız çalışmalı (psql depo kökünden çalıştırılmalı).
-- 2) Her modül kendi doğrulamasını kendi BEGIN ... ROLLBACK bloğunda yapar.
-- =====================================================================
BEGIN;
\i sql/97_cross_queries.sql
ROLLBACK;

-- ===== Modül 2 testleri (M2-S1, M2-S2) =====
BEGIN;
DO $$
DECLARE
    v_yay INTEGER; v_kat INTEGER; v_kitap INTEGER; v_a INTEGER; v_b INTEGER;
    n BIGINT; ilk BIGINT; bagimsiz BIGINT; r RECORD;
BEGIN
    -- M2-S1: en fazla 10 satır, azalan sırada, ilk satır bağımsız hesapla aynı (kitap bazında en yüksek ödünç sayısı)
    SELECT count(*), max(odunc_sayisi) INTO n, ilk FROM (
        SELECT COUNT(*) AS odunc_sayisi
          FROM Odunc_Islemleri o
          JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
          JOIN Kitaplar k ON k.kitap_id = kk.kitap_id
          JOIN Kategoriler kat ON kat.kategori_id = k.kategori_id
         GROUP BY k.kitap_id, k.kitap_adi, kat.kategori_adi
         ORDER BY odunc_sayisi DESC, k.kitap_adi
         LIMIT 10) t;
    SELECT max(c) INTO bagimsiz FROM (
        SELECT COUNT(*) AS c FROM Odunc_Islemleri o JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id GROUP BY kk.kitap_id) x;
    IF n = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: M2-S1 boş sonuç döndürdü'; END IF;
    IF n > 10 THEN RAISE EXCEPTION 'TEST BASARISIZ: M2-S1 10 satırdan fazla döndürdü (%)', n; END IF;
    IF ilk <> bagimsiz THEN RAISE EXCEPTION 'TEST BASARISIZ: M2-S1 en yüksek ödünç sayısı % ama bağımsız hesap %', ilk, bagimsiz; END IF;
    RAISE NOTICE 'OK: M2-S1 en fazla 10 kitap listeliyor, en üstteki ödünç sayısı bağımsız hesapla aynı (%)', ilk;

    -- M2-S2 bilinen veri: A şubesinde 4 nüsha (1 Ödünçte) -> %25,0; B şubesinde hiç nüsha yok -> %0 (sıfıra bölme yok)
    INSERT INTO Subeler (sube_adi) VALUES ('TEST_SUBE_26A') RETURNING sube_id INTO v_a;
    INSERT INTO Subeler (sube_adi) VALUES ('TEST_SUBE_26B') RETURNING sube_id INTO v_b;
    INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('TEST_YAY_26') RETURNING yayinevi_id INTO v_yay;
    INSERT INTO Kategoriler (kategori_adi) VALUES ('TEST_KAT_26') RETURNING kategori_id INTO v_kat;
    INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi) VALUES (v_yay, v_kat, 'TEST_KITAP_26') RETURNING kitap_id INTO v_kitap;
    INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum) VALUES
        (v_kitap, v_a, 'T26-1', 'Ödünçte'), (v_kitap, v_a, 'T26-2', 'Rafta'),
        (v_kitap, v_a, 'T26-3', 'Rafta'),   (v_kitap, v_a, 'T26-4', 'Rafta');

    FOR r IN
        WITH sube_nusha AS (
            SELECT s.sube_id, s.sube_adi, COUNT(kk.kopya_id) AS toplam_nusha,
                   COUNT(kk.kopya_id) FILTER (WHERE kk.durum = 'Ödünçte') AS oduncte_nusha
              FROM Subeler s LEFT JOIN Kitap_Kopyalari kk ON kk.sube_id = s.sube_id
             GROUP BY s.sube_id, s.sube_adi)
        SELECT sube_adi, toplam_nusha, oduncte_nusha,
               CASE WHEN toplam_nusha = 0 THEN 0 ELSE ROUND(100.0 * oduncte_nusha / toplam_nusha, 1) END AS doluluk_yuzdesi
          FROM sube_nusha WHERE sube_adi IN ('TEST_SUBE_26A', 'TEST_SUBE_26B')
    LOOP
        IF r.sube_adi = 'TEST_SUBE_26A' AND (r.toplam_nusha <> 4 OR r.oduncte_nusha <> 1 OR r.doluluk_yuzdesi <> 25.0) THEN
            RAISE EXCEPTION 'TEST BASARISIZ: A şubesi beklenen (4,1,25.0), bulunan (%,%,%)', r.toplam_nusha, r.oduncte_nusha, r.doluluk_yuzdesi;
        END IF;
        IF r.sube_adi = 'TEST_SUBE_26B' AND (r.toplam_nusha <> 0 OR r.doluluk_yuzdesi <> 0) THEN
            RAISE EXCEPTION 'TEST BASARISIZ: B şubesi beklenen (0,0), bulunan (%,%)', r.toplam_nusha, r.doluluk_yuzdesi;
        END IF;
    END LOOP;
    RAISE NOTICE 'OK: M2-S2 elle hesaplanan doluluk (4 nüshadan 1 ödünçte = %%25,0) ve nüshasız şube (%%0) doğru';

    -- Boş veri: tüm nüshalar silinse bile iki sorgu hatasız çalışır (işlem sonunda geri alınır)
    TRUNCATE Kitap_Kopyalari CASCADE;
    SELECT count(*) INTO n FROM (
        SELECT RANK() OVER (ORDER BY COUNT(*) DESC) AS sira, k.kitap_adi, kat.kategori_adi, COUNT(*) AS odunc_sayisi
          FROM Odunc_Islemleri o
          JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
          JOIN Kitaplar k ON k.kitap_id = kk.kitap_id
          JOIN Kategoriler kat ON kat.kategori_id = k.kategori_id
         GROUP BY k.kitap_id, k.kitap_adi, kat.kategori_adi
         ORDER BY odunc_sayisi DESC, k.kitap_adi LIMIT 10) t;
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: boş veride M2-S1 % satır döndü', n; END IF;
    SELECT count(*) INTO n FROM (
        WITH sube_nusha AS (
            SELECT s.sube_id, s.sube_adi, COUNT(kk.kopya_id) AS toplam_nusha,
                   COUNT(kk.kopya_id) FILTER (WHERE kk.durum = 'Ödünçte') AS oduncte_nusha
              FROM Subeler s LEFT JOIN Kitap_Kopyalari kk ON kk.sube_id = s.sube_id
             GROUP BY s.sube_id, s.sube_adi)
        SELECT sube_adi,
               CASE WHEN toplam_nusha = 0 THEN 0 ELSE ROUND(100.0 * oduncte_nusha / toplam_nusha, 1) END AS doluluk_yuzdesi
          FROM sube_nusha) t;
    IF n <> (SELECT count(*) FROM Subeler) THEN RAISE EXCEPTION 'TEST BASARISIZ: boş veride M2-S2 her şube için bir satır döndürmedi'; END IF;
    RAISE NOTICE 'OK: boş veride M2-S1 0 satır, M2-S2 her şube için 0 oranlı satır döndürüyor (hata yok)';
END $$;
ROLLBACK;


-- ===== Modül 3 testleri (M3-S1, M3-S2) =====
BEGIN;
DO $$
DECLARE
    v_tip INTEGER; v_tip_adi VARCHAR; v_per INTEGER; v_sube INTEGER; v_yay INTEGER; v_kat INTEGER; v_kitap INTEGER;
    u1 INTEGER; u2 INTEGER; u3 INTEGER;
    k1 INTEGER; k2 INTEGER; k3 INTEGER; k4 INTEGER; k5 INTEGER;
    o1 INTEGER; o2 INTEGER; o3 INTEGER; o4 INTEGER; c2 INTEGER;
    n BIGINT; r RECORD;
BEGIN
    SELECT uyelik_tipi_id, tip_adi INTO v_tip, v_tip_adi FROM Uyelik_Tipleri ORDER BY max_kitap_hakki DESC, uyelik_tipi_id LIMIT 1;
    SELECT personel_id INTO v_per FROM Personel ORDER BY personel_id LIMIT 1;
    IF v_tip IS NULL OR v_per IS NULL THEN
        RAISE EXCEPTION 'TEST BASARISIZ: örnek veride üyelik tipi ve personel olmalı';
    END IF;

    INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash) VALUES (v_tip, 'Test', 'Uye26A', 'test26a@example.com', 'x') RETURNING uye_id INTO u1;
    INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash) VALUES (v_tip, 'Test', 'Uye26B', 'test26b@example.com', 'x') RETURNING uye_id INTO u2;
    INSERT INTO Uyeler (uyelik_tipi_id, ad, soyad, eposta, sifre_hash) VALUES (v_tip, 'Test', 'Uye26C', 'test26c@example.com', 'x') RETURNING uye_id INTO u3;
    INSERT INTO Subeler (sube_adi) VALUES ('TEST_SUBE_26M3') RETURNING sube_id INTO v_sube;
    INSERT INTO Yayinevleri (yayinevi_adi) VALUES ('TEST_YAY_26M3') RETURNING yayinevi_id INTO v_yay;
    INSERT INTO Kategoriler (kategori_adi) VALUES ('TEST_KAT_26M3') RETURNING kategori_id INTO v_kat;
    INSERT INTO Kitaplar (yayinevi_id, kategori_id, kitap_adi) VALUES (v_yay, v_kat, 'TEST_KITAP_26M3') RETURNING kitap_id INTO v_kitap;
    INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum) VALUES (v_kitap, v_sube, 'T26M3-1', 'Ödünçte') RETURNING kopya_id INTO k1;
    INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum) VALUES (v_kitap, v_sube, 'T26M3-2', 'Ödünçte') RETURNING kopya_id INTO k2;
    INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum) VALUES (v_kitap, v_sube, 'T26M3-3', 'Ödünçte') RETURNING kopya_id INTO k3;
    INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum) VALUES (v_kitap, v_sube, 'T26M3-4', 'Ödünçte') RETURNING kopya_id INTO k4;
    INSERT INTO Kitap_Kopyalari (kitap_id, sube_id, barkod, durum) VALUES (v_kitap, v_sube, 'T26M3-5', 'Rafta')   RETURNING kopya_id INTO k5;

    -- M3-S1 bilinen veri: u1 -> 50,00 (Ödenmedi) + 30,00 (Kısmi, 10,00 ödenmiş) = 70,00 borç; u2 -> yalnızca Ödendi/Affedildi => listede olmamalı
    INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, odunc_tarihi, son_teslim_tarihi, durum) VALUES (u1, k1, v_per, CURRENT_DATE - 10, CURRENT_DATE - 5, 'Aktif') RETURNING odunc_id INTO o1;
    INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, odunc_tarihi, son_teslim_tarihi, durum) VALUES (u1, k2, v_per, CURRENT_DATE - 10, CURRENT_DATE - 5, 'Aktif') RETURNING odunc_id INTO o2;
    INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, odunc_tarihi, son_teslim_tarihi, durum) VALUES (u2, k3, v_per, CURRENT_DATE - 10, CURRENT_DATE - 5, 'Aktif') RETURNING odunc_id INTO o3;
    INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, odunc_tarihi, son_teslim_tarihi, durum) VALUES (u2, k4, v_per, CURRENT_DATE - 10, CURRENT_DATE - 5, 'Aktif') RETURNING odunc_id INTO o4;

    INSERT INTO Cezalar (odunc_id, ceza_turu, gecikme_gun, toplam_tutar, odeme_durumu) VALUES (o1, 'Gecikme', 5, 50.00, 'Ödenmedi');
    INSERT INTO Cezalar (odunc_id, ceza_turu, gecikme_gun, toplam_tutar, odeme_durumu) VALUES (o2, 'Gecikme', 3, 30.00, 'Kısmi') RETURNING ceza_id INTO c2;
    INSERT INTO Cezalar (odunc_id, ceza_turu, gecikme_gun, toplam_tutar, odeme_durumu) VALUES (o3, 'Gecikme', 2, 20.00, 'Ödendi');
    INSERT INTO Cezalar (odunc_id, ceza_turu, gecikme_gun, toplam_tutar, odeme_durumu) VALUES (o4, 'Gecikme', 1, 15.00, 'Affedildi');
    INSERT INTO Ceza_Odemeleri (ceza_id, personel_id, tutar, odeme_yontemi, makbuz_no) VALUES (c2, v_per, 10.00, 'Nakit', 'T26M3-MAKBUZ-1');

    SELECT * INTO r FROM (
        SELECT u.uye_id, u.ad, u.soyad, ut.tip_adi, b.ceza_sayisi, b.odenmemis_toplam
          FROM Uyeler u
          JOIN Uyelik_Tipleri ut ON ut.uyelik_tipi_id = u.uyelik_tipi_id
          JOIN (
                SELECT o.uye_id,
                       COUNT(*) AS ceza_sayisi,
                       SUM(GREATEST(c.toplam_tutar - COALESCE(od.odenen, 0), 0)) AS odenmemis_toplam
                  FROM Cezalar c
                  JOIN Odunc_Islemleri o ON o.odunc_id = c.odunc_id
                  LEFT JOIN (SELECT ceza_id, SUM(tutar) AS odenen FROM Ceza_Odemeleri GROUP BY ceza_id) od ON od.ceza_id = c.ceza_id
                 WHERE c.odeme_durumu IN ('Ödenmedi', 'Kısmi')
                 GROUP BY o.uye_id
               ) b ON b.uye_id = u.uye_id
         WHERE b.odenmemis_toplam > 0
         ORDER BY b.odenmemis_toplam DESC, u.uye_id) q
     WHERE q.uye_id = u1;
    IF NOT FOUND THEN RAISE EXCEPTION 'TEST BASARISIZ: M3-S1 borçlu test üyesini listelemedi'; END IF;
    IF r.odenmemis_toplam <> 70.00 OR r.ceza_sayisi <> 2 OR r.tip_adi <> v_tip_adi THEN
        RAISE EXCEPTION 'TEST BASARISIZ: M3-S1 beklenen (70.00, 2, %), bulunan (%, %, %)', v_tip_adi, r.odenmemis_toplam, r.ceza_sayisi, r.tip_adi;
    END IF;
    SELECT count(*) INTO n FROM (
        SELECT o.uye_id
          FROM Cezalar c
          JOIN Odunc_Islemleri o ON o.odunc_id = c.odunc_id
         WHERE c.odeme_durumu IN ('Ödenmedi', 'Kısmi') AND o.uye_id = u2) t;
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: u2 için ödenmemiş ceza olmamalıydı'; END IF;
    RAISE NOTICE 'OK: M3-S1 bilinen veride 70,00 borcu ve üyelik tipini doğru veriyor (ödenen/affedilen cezalar sayılmıyor)';

    -- M3-S2 bilinen veri (yıl 2000): Ocak 2, Şubat 5, Mart 0 (boş ay), Nisan 1 ödünç
    INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, teslim_alan_personel_id, odunc_tarihi, son_teslim_tarihi, teslim_edildigi_tarih, durum)
    SELECT u3, k5, v_per, v_per, d, d + 14, d + 1, 'İade Edildi'
      FROM unnest(ARRAY['2000-01-10','2000-01-20','2000-02-01','2000-02-05','2000-02-10','2000-02-15','2000-02-20','2000-04-01']::date[]) AS d;

    n := 0;
    FOR r IN
        SELECT * FROM (
            WITH aylar AS (
                SELECT generate_series(date_trunc('month', MIN(odunc_tarihi)::timestamp),
                                       date_trunc('month', MAX(odunc_tarihi)::timestamp),
                                       interval '1 month')::date AS ay
                  FROM Odunc_Islemleri
            ), aylik AS (
                SELECT a.ay, COUNT(o.odunc_id) AS odunc_sayisi
                  FROM aylar a
                  LEFT JOIN Odunc_Islemleri o ON date_trunc('month', o.odunc_tarihi::timestamp)::date = a.ay
                 GROUP BY a.ay
            )
            SELECT to_char(ay, 'YYYY-MM') AS donem,
                   odunc_sayisi,
                   LAG(odunc_sayisi) OVER (ORDER BY ay) AS onceki_ay_odunc,
                   odunc_sayisi - LAG(odunc_sayisi) OVER (ORDER BY ay) AS degisim
              FROM aylik
             ORDER BY ay) q
         WHERE q.donem BETWEEN '2000-01' AND '2000-04'
         ORDER BY q.donem
    LOOP
        n := n + 1;
        IF r.donem = '2000-01' AND (r.odunc_sayisi <> 2 OR r.degisim IS NOT NULL) THEN
            RAISE EXCEPTION 'TEST BASARISIZ: M3-S2 2000-01 beklenen (2, NULL), bulunan (%, %)', r.odunc_sayisi, r.degisim;
        ELSIF r.donem = '2000-02' AND (r.odunc_sayisi <> 5 OR r.degisim <> 3) THEN
            RAISE EXCEPTION 'TEST BASARISIZ: M3-S2 2000-02 beklenen (5, 3), bulunan (%, %)', r.odunc_sayisi, r.degisim;
        ELSIF r.donem = '2000-03' AND (r.odunc_sayisi <> 0 OR r.degisim <> -5) THEN
            RAISE EXCEPTION 'TEST BASARISIZ: M3-S2 2000-03 beklenen (0, -5), bulunan (%, %)', r.odunc_sayisi, r.degisim;
        ELSIF r.donem = '2000-04' AND (r.odunc_sayisi <> 1 OR r.degisim <> 1) THEN
            RAISE EXCEPTION 'TEST BASARISIZ: M3-S2 2000-04 beklenen (1, 1), bulunan (%, %)', r.odunc_sayisi, r.degisim;
        END IF;
    END LOOP;
    IF n <> 4 THEN RAISE EXCEPTION 'TEST BASARISIZ: M3-S2 2000-01..2000-04 için 4 satır bekleniyordu, bulunan %', n; END IF;
    RAISE NOTICE 'OK: M3-S2 aylık sayıları ve önceki aya göre değişimi (boş ay dahil) doğru veriyor';

    -- Boş veri: ödünç kaydı yokken iki sorgu da hatasız 0 satır döner (işlem sonunda geri alınır)
    TRUNCATE Odunc_Islemleri CASCADE;
    SELECT count(*) INTO n FROM (
        SELECT o.uye_id FROM Cezalar c JOIN Odunc_Islemleri o ON o.odunc_id = c.odunc_id) t;
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: boş veride ceza kaydı kaldı (%)', n; END IF;
    SELECT count(*) INTO n FROM (
        WITH aylar AS (
            SELECT generate_series(date_trunc('month', MIN(odunc_tarihi)::timestamp),
                                   date_trunc('month', MAX(odunc_tarihi)::timestamp),
                                   interval '1 month')::date AS ay
              FROM Odunc_Islemleri)
        SELECT ay FROM aylar) t;
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: boş veride M3-S2 % satır döndü', n; END IF;
    RAISE NOTICE 'OK: M3-S1 ve M3-S2 boş veride hata vermiyor (0 satır)';
END $$;
ROLLBACK;

