-- BAG-26 | Modül 1 testi (M1-S1, M1-S2). Sorgu dosyasını da çalıştırır (duman testi); depo kökünden çalıştırılmalı.
-- ===== Modül 1 testleri (M1-S1, M1-S2) =====
BEGIN;
\i sql/01_modul1/06_cross_queries.sql
DO $$
DECLARE
    n BIGINT; toplam_uye BIGINT; toplam_odunc BIGINT; ilk BIGINT; bagimsiz BIGINT; v_tip INTEGER; r RECORD;
BEGIN
    -- M1-S1: tip bazlı toplamlar tablodaki toplamlarla aynı olmalı (hiçbir üye ya da ödünç kaybolmamalı, çift sayılmamalı)
    SELECT SUM(uye_sayisi), SUM(odunc_sayisi) INTO toplam_uye, toplam_odunc FROM (
        SELECT COUNT(DISTINCT u.uye_id) AS uye_sayisi, COUNT(o.odunc_id) AS odunc_sayisi
          FROM Uyelik_Tipleri t
          LEFT JOIN Uyeler u ON u.uyelik_tipi_id = t.uyelik_tipi_id
          LEFT JOIN Odunc_Islemleri o ON o.uye_id = u.uye_id
         GROUP BY t.uyelik_tipi_id) x;
    IF toplam_uye <> (SELECT COUNT(*) FROM Uyeler) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: M1-S1 üye toplamı % ama tabloda %', toplam_uye, (SELECT COUNT(*) FROM Uyeler);
    END IF;
    IF toplam_odunc <> (SELECT COUNT(*) FROM Odunc_Islemleri) THEN
        RAISE EXCEPTION 'TEST BASARISIZ: M1-S1 ödünç toplamı % ama tabloda %', toplam_odunc, (SELECT COUNT(*) FROM Odunc_Islemleri);
    END IF;
    RAISE NOTICE 'OK: M1-S1 üye (%) ve ödünç (%) toplamları tablolarla aynı', toplam_uye, toplam_odunc;

    -- M1-S1: üyesi olmayan üyelik tipi de listelenir, sıfıra bölme hatası olmaz
    INSERT INTO Uyelik_Tipleri (tip_adi, max_kitap_hakki, max_odunc_gun) VALUES ('TEST_TIP_26', 1, 7) RETURNING uyelik_tipi_id INTO v_tip;
    FOR r IN
        WITH tip_ozet AS (
            SELECT t.tip_adi, COUNT(DISTINCT u.uye_id) AS uye_sayisi, COUNT(o.odunc_id) AS odunc_sayisi
              FROM Uyelik_Tipleri t
              LEFT JOIN Uyeler u ON u.uyelik_tipi_id = t.uyelik_tipi_id
              LEFT JOIN Odunc_Islemleri o ON o.uye_id = u.uye_id
             GROUP BY t.uyelik_tipi_id, t.tip_adi)
        SELECT tip_adi, uye_sayisi, ROUND(odunc_sayisi::numeric / NULLIF(uye_sayisi, 0), 2) AS oran
          FROM tip_ozet WHERE tip_adi = 'TEST_TIP_26'
    LOOP
        IF r.uye_sayisi <> 0 OR r.oran IS NOT NULL THEN
            RAISE EXCEPTION 'TEST BASARISIZ: üyesiz tip beklenen (0, NULL), bulunan (%, %)', r.uye_sayisi, r.oran;
        END IF;
        n := 1;
    END LOOP;
    IF n IS DISTINCT FROM 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: M1-S1 üyesiz tipi listelemedi'; END IF;
    RAISE NOTICE 'OK: M1-S1 üyesiz üyelik tipi 0 üye ve boş oranla listeleniyor (sıfıra bölme yok)';

    -- M1-S2: en fazla 5 satır, en üstteki sayı bağımsız hesapla aynı
    SELECT COUNT(*), MAX(verilen_odunc) INTO n, ilk FROM (
        SELECT COUNT(o.odunc_id) AS verilen_odunc
          FROM Odunc_Islemleri o
          JOIN Personel p ON p.personel_id = o.veren_personel_id
          JOIN Roller   ro ON ro.rol_id    = p.rol_id
          JOIN Subeler  s  ON s.sube_id    = p.sube_id
         GROUP BY p.personel_id, p.ad, p.soyad, ro.rol_adi, s.sube_adi
         ORDER BY verilen_odunc DESC LIMIT 5) t;
    SELECT MAX(c) INTO bagimsiz FROM (SELECT COUNT(*) AS c FROM Odunc_Islemleri GROUP BY veren_personel_id) x;
    IF n = 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: M1-S2 boş sonuç döndürdü'; END IF;
    IF n > 5 THEN RAISE EXCEPTION 'TEST BASARISIZ: M1-S2 5 satırdan fazla döndürdü (%)', n; END IF;
    IF ilk <> bagimsiz THEN RAISE EXCEPTION 'TEST BASARISIZ: M1-S2 en yüksek sayı % ama bağımsız hesap %', ilk, bagimsiz; END IF;
    RAISE NOTICE 'OK: M1-S2 en fazla 5 personel listeliyor, en üstteki ödünç sayısı bağımsız hesapla aynı (%)', ilk;

    -- Boş veri: ödünç kaydı yokken iki sorgu da hatasız çalışır (işlem sonunda geri alınır)
    TRUNCATE Odunc_Islemleri CASCADE;
    SELECT COUNT(*) INTO n FROM (
        SELECT o.veren_personel_id FROM Odunc_Islemleri o GROUP BY o.veren_personel_id) t;
    IF n <> 0 THEN RAISE EXCEPTION 'TEST BASARISIZ: boş veride M1-S2 % satır döndü', n; END IF;
    SELECT COUNT(*) INTO n FROM (
        SELECT t.uyelik_tipi_id FROM Uyelik_Tipleri t
          LEFT JOIN Uyeler u ON u.uyelik_tipi_id = t.uyelik_tipi_id
          LEFT JOIN Odunc_Islemleri o ON o.uye_id = u.uye_id
         GROUP BY t.uyelik_tipi_id) t;
    IF n <> (SELECT COUNT(*) FROM Uyelik_Tipleri) THEN RAISE EXCEPTION 'TEST BASARISIZ: boş veride M1-S1 her tip için satır döndürmedi'; END IF;
    RAISE NOTICE 'OK: boş veride M1-S1 her tip için satır, M1-S2 0 satır döndürüyor (hata yok)';
END $$;
ROLLBACK;
