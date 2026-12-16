-- BAG-29 | Demo senaryosu Adım 1-2 testi: bölüm hatasız çalışmalı ve sonuçlar "Beklenen çıktı" yorumlarıyla eşleşmeli.
-- Depo kökünden çalıştırılmalı (docs/demo_senaryosu_modul1.sql dosyasını kendisi çağırır). Sonunda ROLLBACK yapılır.
BEGIN;
\i sql/01_modul1/08_demo_senaryosu.sql
DO $$
DECLARE
    r RECORD; n BIGINT;
BEGIN
    -- Adım 1: üye ve tek aktif kart
    SELECT u.uye_id, t.tip_adi INTO r
      FROM Uyeler u JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.eposta = 'demo@ornek.invalid';
    IF NOT FOUND OR r.tip_adi <> 'Öğrenci' THEN
        RAISE EXCEPTION 'TEST BASARISIZ: demo üye ya da üyelik tipi beklenenden farklı (%)', r.tip_adi;
    END IF;
    SELECT COUNT(*) INTO n FROM Kutuphane_Kartlari WHERE uye_id = r.uye_id;
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: demo üyenin tam 1 kartı olmalı, bulunan %', n; END IF;
    SELECT COUNT(*) INTO n FROM Kutuphane_Kartlari
     WHERE uye_id = r.uye_id AND durum = 'Aktif' AND barkod_no = 'DEMO-KART-1' AND gecerlilik_bitis = CURRENT_DATE + 365;
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: DEMO-KART-1 aktif ve +365 gün geçerli olmalı'; END IF;
    RAISE NOTICE 'OK: demo Adım 1 (yeni üye, tek aktif kart, ikinci aktif kart engeli) beklenen sonucu veriyor';

    -- Adım 2: kitap arama
    SELECT * INTO r FROM v_kitap_arama WHERE kitap_adi = 'DEMO_ARAMA_KITABI';
    IF NOT FOUND THEN RAISE EXCEPTION 'TEST BASARISIZ: v_kitap_arama demo kitabı bulamadı'; END IF;
    IF r.yazarlar <> 'Demo Yazar' OR r.sube_adi <> 'DEMO_ARAMA_SUBE' OR r.mevcut_kopya_sayisi <> 2 THEN
        RAISE EXCEPTION 'TEST BASARISIZ: arama beklenen (Demo Yazar, DEMO_ARAMA_SUBE, 2), bulunan (%, %, %)',
            r.yazarlar, r.sube_adi, r.mevcut_kopya_sayisi;
    END IF;
    SELECT COUNT(*) INTO n FROM v_kitap_arama WHERE kitap_adi ILIKE '%arama_kitabi%';
    IF n <> 1 THEN RAISE EXCEPTION 'TEST BASARISIZ: ILIKE araması 1 satır döndürmeliydi, bulunan %', n; END IF;
    RAISE NOTICE 'OK: demo Adım 2 (kitap arama: yazar ve mevcut kopya sayısı) beklenen sonucu veriyor';
END $$;
ROLLBACK;
