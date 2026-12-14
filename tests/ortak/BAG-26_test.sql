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
