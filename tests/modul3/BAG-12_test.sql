-- ============================================================
-- BAĞDAT — Modül 3 testleri                               [BAG-12]
-- Konum önerisi: tests/modul3/BAG-12_test.sql
--
-- ÖNKOŞUL (bu sırayla kurulu olmalı):
--   Modül 1-2 tabloları + 03_modul3_tablolar.sql + 04_modul3_ornek_veri.sql
--   + 05_modul3_yordamlar.sql + 06_modul3_rezervasyon_gorevi.sql
--
-- Testler 04'teki örnek veri senaryolarına dayanır, ama numara yazmaz;
-- "cezalı üye", "süresi geçmiş ödünç" gibi anlamla arar.
-- Her test kendi işleminde çalışır ve ROLLBACK ile biter: veritabanı
-- kirlenmez, testler istendiği kadar tekrarlanabilir.
-- Bir test başarısız olursa betik, hangi testin neden bozulduğunu
-- yazan bir hatayla DURUR. Hepsi geçerse en sonda "TÜM TESTLER GEÇTİ" yazar.
-- ============================================================

\set ON_ERROR_STOP on

-- ------------------------------------------------------------
-- Yardımcılar (yalnızca bu oturumda yaşar, kalıcı bir şey bırakmaz)
-- ------------------------------------------------------------

-- Herhangi bir personel
CREATE OR REPLACE FUNCTION pg_temp.t_personel() RETURNS INTEGER
LANGUAGE sql AS $$
    SELECT MIN(personel_id) FROM Personel
$$;

-- Ödünç alabilecek durumda bir üye (aktif, cezasız, kitap hakkı boş)
CREATE OR REPLACE FUNCTION pg_temp.t_uygun_uye(p_haric INTEGER DEFAULT NULL)
RETURNS INTEGER
LANGUAGE sql AS $$
    SELECT u.uye_id
      FROM Uyeler u
      JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.durum = 'Aktif'
       AND (u.uyelik_bitis_tarihi IS NULL OR u.uyelik_bitis_tarihi >= CURRENT_DATE)
       AND (p_haric IS NULL OR u.uye_id <> p_haric)
       AND NOT EXISTS (SELECT 1
                         FROM Cezalar c
                         JOIN Odunc_Islemleri o ON o.odunc_id = c.odunc_id
                        WHERE o.uye_id = u.uye_id
                          AND c.odeme_durumu IN ('Ödenmedi', 'Kısmi'))
       AND (SELECT COUNT(*) FROM Odunc_Islemleri o
             WHERE o.uye_id = u.uye_id
               AND o.teslim_edildigi_tarih IS NULL
               AND o.durum <> 'Kayıp') < t.max_kitap_hakki
     ORDER BY u.uye_id
     LIMIT 1
$$;

-- "Bu SQL hata vermeli ve hata mesajı şu parçayı içermeli"
CREATE OR REPLACE FUNCTION pg_temp.t_hata_bekle(p_sql TEXT, p_parca TEXT)
RETURNS VOID
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        EXECUTE p_sql;
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM LIKE '%' || p_parca || '%' THEN
            RETURN;     -- beklenen hata geldi: test geçti
        END IF;
        RAISE EXCEPTION 'Beklenen hata parçası "%" değil; gelen hata: %', p_parca, SQLERRM;
    END;
    RAISE EXCEPTION 'Hata bekleniyordu ("%") ama işlem BAŞARILI oldu: %', p_parca, p_sql;
END;
$$;


-- ============================================================
-- A) sp_odunc_ver
-- ============================================================

-- T01: Ödenmemiş cezası olan üyeye ödünç verilmez
BEGIN;
DO $$
DECLARE
    v_uye   INTEGER;
    v_kopya INTEGER;
BEGIN
    SELECT o.uye_id INTO v_uye
      FROM Cezalar c
      JOIN Odunc_Islemleri o ON o.odunc_id = c.odunc_id
     WHERE c.odeme_durumu IN ('Ödenmedi', 'Kısmi')
     ORDER BY o.uye_id
     LIMIT 1;
    SELECT kopya_id INTO v_kopya
      FROM Kitap_Kopyalari WHERE durum = 'Rafta' ORDER BY kopya_id LIMIT 1;
    ASSERT v_uye IS NOT NULL AND v_kopya IS NOT NULL,
        'T01: örnek veri eksik (cezalı üye veya rafta nüsha yok)';

    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_odunc_ver(%s, %s, %s)', v_uye, v_kopya, pg_temp.t_personel()),
        'ödenmemiş cezası');
    RAISE NOTICE 'T01 OK: cezalı üyeye ödünç verilmedi';
END $$;
ROLLBACK;

-- T02: Zaten ödünçte olan nüsha ikinci kişiye verilmez
BEGIN;
DO $$
DECLARE
    v_uye   INTEGER := pg_temp.t_uygun_uye();
    v_kopya INTEGER;
BEGIN
    SELECT kopya_id INTO v_kopya
      FROM Kitap_Kopyalari WHERE durum = 'Ödünçte' ORDER BY kopya_id LIMIT 1;
    ASSERT v_uye IS NOT NULL AND v_kopya IS NOT NULL,
        'T02: örnek veri eksik (uygun üye veya ödünçte nüsha yok)';

    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_odunc_ver(%s, %s, %s)', v_uye, v_kopya, pg_temp.t_personel()),
        'Nüsha ödünç verilemez');
    RAISE NOTICE 'T02 OK: ödünçteki nüsha tekrar verilmedi';
END $$;
ROLLBACK;

-- T03: Başarılı ödünç: kayıt açılır, süre kurala göre hesaplanır, nüsha Ödünçte olur
BEGIN;
DO $$
DECLARE
    v_uye   INTEGER := pg_temp.t_uygun_uye();
    v_kopya INTEGER;
    v_odunc INTEGER;
    v_gun   INTEGER;
    v_r     Odunc_Islemleri%ROWTYPE;
BEGIN
    SELECT kopya_id INTO v_kopya
      FROM Kitap_Kopyalari WHERE durum = 'Rafta' ORDER BY kopya_id LIMIT 1;
    ASSERT v_uye IS NOT NULL AND v_kopya IS NOT NULL,
        'T03: örnek veri eksik (uygun üye veya rafta nüsha yok)';

    v_odunc := sp_odunc_ver(v_uye, v_kopya, pg_temp.t_personel());

    SELECT * INTO v_r FROM Odunc_Islemleri WHERE odunc_id = v_odunc;
    SELECT t.max_odunc_gun INTO v_gun
      FROM Uyeler u JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.uye_id = v_uye;

    ASSERT v_r.uye_id = v_uye AND v_r.kopya_id = v_kopya,
        'T03: ödünç kaydı yanlış üye/nüshaya yazıldı';
    ASSERT v_r.durum = 'Aktif' AND v_r.teslim_edildigi_tarih IS NULL,
        'T03: yeni ödünç Aktif ve iade edilmemiş olmalı';
    ASSERT v_r.son_teslim_tarihi = CURRENT_DATE + v_gun,
        'T03: son teslim tarihi bugün + max_odunc_gun olmalı';
    ASSERT (SELECT durum FROM Kitap_Kopyalari WHERE kopya_id = v_kopya) = 'Ödünçte',
        'T03: nüsha durumu Ödünçte olmalı';
    RAISE NOTICE 'T03 OK: başarılı ödünç';
END $$;
ROLLBACK;

-- T04: Kitap hakkı dolunca yeni ödünç verilmez
BEGIN;
DO $$
DECLARE
    v_uye   INTEGER := pg_temp.t_uygun_uye();
    v_kalan INTEGER;
    v_rafta INTEGER;
    v_kopya INTEGER;
BEGIN
    ASSERT v_uye IS NOT NULL, 'T04: örnek veri eksik (uygun üye yok)';

    SELECT t.max_kitap_hakki
           - (SELECT COUNT(*) FROM Odunc_Islemleri o
               WHERE o.uye_id = u.uye_id
                 AND o.teslim_edildigi_tarih IS NULL
                 AND o.durum <> 'Kayıp')
      INTO v_kalan
      FROM Uyeler u JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE u.uye_id = v_uye;
    SELECT COUNT(*) INTO v_rafta FROM Kitap_Kopyalari WHERE durum = 'Rafta';

    IF v_rafta < v_kalan THEN
        RAISE NOTICE 'T04 ATLANDI: yeterli rafta nüsha yok (var: %, gerekli: %)', v_rafta, v_kalan;
        RETURN;
    END IF;

    FOR i IN 1..v_kalan LOOP
        SELECT kopya_id INTO v_kopya
          FROM Kitap_Kopyalari WHERE durum = 'Rafta' ORDER BY kopya_id LIMIT 1;
        PERFORM sp_odunc_ver(v_uye, v_kopya, pg_temp.t_personel());
    END LOOP;

    -- hak doldu: bir sonraki deneme reddedilmeli (hata, nüsha kontrolünden önce gelir)
    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_odunc_ver(%s, %s, %s)', v_uye, v_kopya, pg_temp.t_personel()),
        'Kitap hakkı dolu');
    RAISE NOTICE 'T04 OK: kitap hakkı dolunca reddedildi';
END $$;
ROLLBACK;

-- T05: Rezerve nüshayı başkası alamaz; rezervasyon sahibi alır, rezervasyon kapanır
BEGIN;
DO $$
DECLARE
    v_sahip INTEGER;
    v_kopya INTEGER;
    v_rez   INTEGER;
    v_baska INTEGER;
BEGIN
    SELECT uye_id, ayrilan_kopya_id, kitap_rezervasyon_id
      INTO v_sahip, v_kopya, v_rez
      FROM Kitap_Rezervasyonlari
     WHERE durum = 'Hazır' AND son_alma_zamani >= NOW()
     ORDER BY kitap_rezervasyon_id
     LIMIT 1;
    v_baska := pg_temp.t_uygun_uye(v_sahip);
    ASSERT v_sahip IS NOT NULL AND v_baska IS NOT NULL,
        'T05: örnek veri eksik (süresi geçmemiş Hazır rezervasyon veya ikinci uygun üye yok)';

    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_odunc_ver(%s, %s, %s)', v_baska, v_kopya, pg_temp.t_personel()),
        'başka bir üye için ayrılmış');

    PERFORM sp_odunc_ver(v_sahip, v_kopya, pg_temp.t_personel());
    ASSERT (SELECT durum FROM Kitap_Rezervasyonlari WHERE kitap_rezervasyon_id = v_rez) = 'Teslim Alındı',
        'T05: rezervasyon Teslim Alındı olmalı';
    ASSERT (SELECT durum FROM Kitap_Kopyalari WHERE kopya_id = v_kopya) = 'Ödünçte',
        'T05: nüsha Ödünçte olmalı';
    RAISE NOTICE 'T05 OK: rezerve nüsha yalnızca sahibine verildi';
END $$;
ROLLBACK;


-- ============================================================
-- B) sp_iade_al
-- ============================================================

-- T06: Geç iade: gecikme cezası doğru gün ve tutarla yazılır
BEGIN;
DO $$
DECLARE
    v_odunc  INTEGER;
    v_gun    INTEGER;
    v_gunluk DECIMAL(6,2);
    v_ceza   INTEGER;
    v_c      Cezalar%ROWTYPE;
BEGIN
    SELECT o.odunc_id, CURRENT_DATE - o.son_teslim_tarihi, t.gunluk_ceza_tutari
      INTO v_odunc, v_gun, v_gunluk
      FROM Odunc_Islemleri o
      JOIN Uyeler u ON u.uye_id = o.uye_id
      JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE o.teslim_edildigi_tarih IS NULL
       AND o.durum IN ('Aktif', 'Gecikmiş')
       AND o.son_teslim_tarihi < CURRENT_DATE
       AND t.gunluk_ceza_tutari > 0
     ORDER BY o.odunc_id
     LIMIT 1;
    ASSERT v_odunc IS NOT NULL, 'T06: örnek veri eksik (süresi geçmiş açık ödünç yok)';

    v_ceza := sp_iade_al(v_odunc, pg_temp.t_personel());

    ASSERT v_ceza IS NOT NULL, 'T06: gecikme cezası yazılmadı';
    SELECT * INTO v_c FROM Cezalar WHERE ceza_id = v_ceza;
    ASSERT v_c.odunc_id = v_odunc AND v_c.ceza_turu = 'Gecikme',
        'T06: ceza türü Gecikme olmalı ve bu ödünce bağlı olmalı';
    ASSERT v_c.gecikme_gun = v_gun, 'T06: gecikme günü yanlış';
    ASSERT v_c.toplam_tutar = v_gun * v_gunluk, 'T06: toplam tutar gün x günlük ceza olmalı';
    ASSERT v_c.odeme_durumu = 'Ödenmedi', 'T06: yeni ceza Ödenmedi olmalı';
    ASSERT (SELECT durum FROM Odunc_Islemleri WHERE odunc_id = v_odunc) = 'İade Edildi',
        'T06: ödünç İade Edildi olmalı';
    ASSERT (SELECT teslim_edildigi_tarih FROM Odunc_Islemleri WHERE odunc_id = v_odunc) = CURRENT_DATE,
        'T06: teslim tarihi bugün olmalı';
    RAISE NOTICE 'T06 OK: geç iade, % gün, ceza yazıldı', v_gun;
END $$;
ROLLBACK;

-- T07: Zamanında iade: ceza yok, kimse beklemiyorsa nüsha Rafta
BEGIN;
DO $$
DECLARE
    v_odunc INTEGER;
    v_kopya INTEGER;
    v_ceza  INTEGER;
BEGIN
    SELECT o.odunc_id, o.kopya_id INTO v_odunc, v_kopya
      FROM Odunc_Islemleri o
      JOIN Kitap_Kopyalari k ON k.kopya_id = o.kopya_id
     WHERE o.teslim_edildigi_tarih IS NULL
       AND o.durum = 'Aktif'
       AND o.son_teslim_tarihi >= CURRENT_DATE
       AND NOT EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari r
                        WHERE r.kitap_id = k.kitap_id AND r.durum = 'Beklemede')
     ORDER BY o.odunc_id
     LIMIT 1;
    ASSERT v_odunc IS NOT NULL,
        'T07: örnek veri eksik (zamanında, bekleyeni olmayan açık ödünç yok)';

    v_ceza := sp_iade_al(v_odunc, pg_temp.t_personel());

    ASSERT v_ceza IS NULL, 'T07: zamanında iadede ceza yazılmamalı';
    ASSERT NOT EXISTS (SELECT 1 FROM Cezalar WHERE odunc_id = v_odunc),
        'T07: bu ödünç için ceza kaydı olmamalı';
    ASSERT (SELECT durum FROM Kitap_Kopyalari WHERE kopya_id = v_kopya) = 'Rafta',
        'T07: nüsha Rafta olmalı';
    RAISE NOTICE 'T07 OK: zamanında iade, ceza yok, nüsha rafta';
END $$;
ROLLBACK;

-- T08: İade edilen nüsha, sırada bekleyen ilk rezervasyona ayrılır
BEGIN;
DO $$
DECLARE
    v_odunc INTEGER;
    v_kopya INTEGER;
    v_kitap INTEGER;
    v_ilk   INTEGER;
BEGIN
    SELECT o.odunc_id, o.kopya_id, k.kitap_id INTO v_odunc, v_kopya, v_kitap
      FROM Odunc_Islemleri o
      JOIN Kitap_Kopyalari k ON k.kopya_id = o.kopya_id
     WHERE o.teslim_edildigi_tarih IS NULL
       AND o.durum = 'Aktif'
       AND o.son_teslim_tarihi >= CURRENT_DATE
       AND EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari r
                    WHERE r.kitap_id = k.kitap_id AND r.durum = 'Beklemede')
     ORDER BY o.odunc_id
     LIMIT 1;
    ASSERT v_odunc IS NOT NULL,
        'T08: örnek veri eksik (kitabı için bekleyeni olan açık ödünç yok)';

    SELECT kitap_rezervasyon_id INTO v_ilk
      FROM Kitap_Rezervasyonlari
     WHERE kitap_id = v_kitap AND durum = 'Beklemede'
     ORDER BY talep_zamani, kitap_rezervasyon_id
     LIMIT 1;

    PERFORM sp_iade_al(v_odunc, pg_temp.t_personel());

    ASSERT (SELECT durum FROM Kitap_Kopyalari WHERE kopya_id = v_kopya) = 'Rezerve',
        'T08: nüsha Rezerve olmalı';
    ASSERT (SELECT durum FROM Kitap_Rezervasyonlari WHERE kitap_rezervasyon_id = v_ilk) = 'Hazır',
        'T08: sıradaki ilk rezervasyon Hazır olmalı';
    ASSERT (SELECT ayrilan_kopya_id FROM Kitap_Rezervasyonlari WHERE kitap_rezervasyon_id = v_ilk) = v_kopya,
        'T08: rezervasyona iade edilen nüsha ayrılmalı';
    ASSERT (SELECT son_alma_zamani FROM Kitap_Rezervasyonlari WHERE kitap_rezervasyon_id = v_ilk) > NOW(),
        'T08: son alma zamanı gelecekte olmalı';
    RAISE NOTICE 'T08 OK: iade edilen nüsha sıradaki rezervasyona ayrıldı';
END $$;
ROLLBACK;

-- T09: Aynı ödünç ikinci kez iade alınamaz
BEGIN;
DO $$
DECLARE
    v_odunc INTEGER;
BEGIN
    SELECT odunc_id INTO v_odunc
      FROM Odunc_Islemleri
     WHERE teslim_edildigi_tarih IS NULL AND durum = 'Aktif'
     ORDER BY odunc_id LIMIT 1;
    ASSERT v_odunc IS NOT NULL, 'T09: örnek veri eksik (açık ödünç yok)';

    PERFORM sp_iade_al(v_odunc, pg_temp.t_personel());
    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_iade_al(%s, %s)', v_odunc, pg_temp.t_personel()),
        'zaten iade edilmiş');
    RAISE NOTICE 'T09 OK: çift iade reddedildi';
END $$;
ROLLBACK;


-- ============================================================
-- C) sp_sure_uzat
-- ============================================================

-- T10: Başarılı uzatma: tarih ilerler, sayaç artar, geçmişe yazılır
BEGIN;
DO $$
DECLARE
    v_odunc INTEGER;
    v_eski  DATE;
    v_say   INTEGER;
    v_gun   INTEGER;
    v_yeni  DATE;
BEGIN
    SELECT o.odunc_id, o.son_teslim_tarihi, o.uzatma_sayisi, t.max_odunc_gun
      INTO v_odunc, v_eski, v_say, v_gun
      FROM Odunc_Islemleri o
      JOIN Kitap_Kopyalari k ON k.kopya_id = o.kopya_id
      JOIN Uyeler u ON u.uye_id = o.uye_id
      JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE o.teslim_edildigi_tarih IS NULL
       AND o.durum = 'Aktif'
       AND o.son_teslim_tarihi >= CURRENT_DATE
       AND o.uzatma_sayisi < t.max_uzatma_sayisi
       AND NOT EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari r
                        WHERE r.kitap_id = k.kitap_id AND r.durum = 'Beklemede')
     ORDER BY o.odunc_id
     LIMIT 1;
    ASSERT v_odunc IS NOT NULL, 'T10: örnek veri eksik (uzatılabilir açık ödünç yok)';

    v_yeni := sp_sure_uzat(v_odunc);

    ASSERT v_yeni = v_eski + v_gun, 'T10: yeni tarih eski tarih + max_odunc_gun olmalı';
    ASSERT (SELECT son_teslim_tarihi FROM Odunc_Islemleri WHERE odunc_id = v_odunc) = v_yeni,
        'T10: ödünç kaydındaki son teslim tarihi güncellenmeli';
    ASSERT (SELECT uzatma_sayisi FROM Odunc_Islemleri WHERE odunc_id = v_odunc) = v_say + 1,
        'T10: uzatma sayısı 1 artmalı';
    ASSERT EXISTS (SELECT 1 FROM Odunc_Uzatmalar
                    WHERE odunc_id = v_odunc AND eski_son_tarih = v_eski AND yeni_son_tarih = v_yeni),
        'T10: Odunc_Uzatmalar tablosuna kayıt düşmeli';
    RAISE NOTICE 'T10 OK: uzatma başarılı';
END $$;
ROLLBACK;

-- T11: Uzatma hakkı dolunca uzatılamaz
BEGIN;
DO $$
DECLARE
    v_odunc INTEGER;
    v_max   INTEGER;
BEGIN
    SELECT o.odunc_id, t.max_uzatma_sayisi INTO v_odunc, v_max
      FROM Odunc_Islemleri o
      JOIN Kitap_Kopyalari k ON k.kopya_id = o.kopya_id
      JOIN Uyeler u ON u.uye_id = o.uye_id
      JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE o.teslim_edildigi_tarih IS NULL
       AND o.durum = 'Aktif'
       AND o.son_teslim_tarihi >= CURRENT_DATE
       AND NOT EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari r
                        WHERE r.kitap_id = k.kitap_id AND r.durum = 'Beklemede')
     ORDER BY o.odunc_id
     LIMIT 1;
    ASSERT v_odunc IS NOT NULL, 'T11: örnek veri eksik (uygun açık ödünç yok)';

    UPDATE Odunc_Islemleri SET uzatma_sayisi = v_max WHERE odunc_id = v_odunc;
    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_sure_uzat(%s)', v_odunc),
        'Uzatma hakkı dolu');
    RAISE NOTICE 'T11 OK: hak dolunca uzatma reddedildi';
END $$;
ROLLBACK;

-- T12: Süresi geçmiş (Gecikmiş) ödünç uzatılamaz
BEGIN;
DO $$
DECLARE
    v_odunc INTEGER;
BEGIN
    SELECT odunc_id INTO v_odunc
      FROM Odunc_Islemleri
     WHERE teslim_edildigi_tarih IS NULL AND durum = 'Gecikmiş'
     ORDER BY odunc_id LIMIT 1;
    ASSERT v_odunc IS NOT NULL, 'T12: örnek veri eksik (Gecikmiş açık ödünç yok)';

    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_sure_uzat(%s)', v_odunc),
        'durumu Aktif olan');
    RAISE NOTICE 'T12 OK: gecikmiş ödünç uzatılmadı';
END $$;
ROLLBACK;

-- T13: Kitap için bekleyen rezervasyon varsa uzatılamaz
BEGIN;
DO $$
DECLARE
    v_odunc INTEGER;
BEGIN
    SELECT o.odunc_id INTO v_odunc
      FROM Odunc_Islemleri o
      JOIN Kitap_Kopyalari k ON k.kopya_id = o.kopya_id
      JOIN Uyeler u ON u.uye_id = o.uye_id
      JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
     WHERE o.teslim_edildigi_tarih IS NULL
       AND o.durum = 'Aktif'
       AND o.son_teslim_tarihi >= CURRENT_DATE
       AND o.uzatma_sayisi < t.max_uzatma_sayisi
       AND EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari r
                    WHERE r.kitap_id = k.kitap_id AND r.durum = 'Beklemede')
     ORDER BY o.odunc_id
     LIMIT 1;
    ASSERT v_odunc IS NOT NULL,
        'T13: örnek veri eksik (bekleyeni olan, uzatılabilir açık ödünç yok)';

    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_sure_uzat(%s)', v_odunc),
        'bekleyen rezervasyon');
    RAISE NOTICE 'T13 OK: bekleyeni olan kitap uzatılmadı';
END $$;
ROLLBACK;


-- ============================================================
-- D) sp_rezervasyon_kapat (zamanlanmış görev)
-- ============================================================

-- T14: Süresi geçen Hazır rezervasyonlar kapanır, nüsha serbest kalır,
--      süresi geçmeyenlere dokunulmaz, ikinci çalıştırma 0 döner
BEGIN;
DO $$
DECLARE
    v_beklenen INTEGER;
    v_gecerli  INTEGER;
    v_ids      INTEGER[];
    v_kopyalar INTEGER[];
BEGIN
    SELECT COUNT(*), array_agg(kitap_rezervasyon_id), array_agg(ayrilan_kopya_id)
      INTO v_beklenen, v_ids, v_kopyalar
      FROM Kitap_Rezervasyonlari
     WHERE durum = 'Hazır' AND son_alma_zamani < NOW();
    SELECT COUNT(*) INTO v_gecerli
      FROM Kitap_Rezervasyonlari
     WHERE durum = 'Hazır' AND son_alma_zamani >= NOW();
    ASSERT v_beklenen >= 1,
        'T14: örnek veri eksik (süresi geçmiş Hazır rezervasyon yok)';

    ASSERT sp_rezervasyon_kapat() = v_beklenen,
        'T14: kapatılan sayısı, süresi geçmiş Hazır sayısına eşit olmalı';

    ASSERT NOT EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari
                        WHERE durum = 'Hazır' AND son_alma_zamani < NOW()),
        'T14: süresi geçmiş Hazır rezervasyon kalmamalı';
    ASSERT (SELECT COUNT(*) FROM Kitap_Rezervasyonlari
             WHERE kitap_rezervasyon_id = ANY (v_ids) AND durum = 'Süresi Doldu') = v_beklenen,
        'T14: hepsi Süresi Doldu olmalı';
    ASSERT NOT EXISTS (
        SELECT 1 FROM Kitap_Kopyalari k
         WHERE k.kopya_id = ANY (v_kopyalar)
           AND k.durum = 'Rezerve'
           AND NOT EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari r
                            WHERE r.ayrilan_kopya_id = k.kopya_id AND r.durum = 'Hazır')),
        'T14: nüsha Rezerve kalmış ama onu bekleyen Hazır rezervasyon yok';
    ASSERT (SELECT COUNT(*) FROM Kitap_Rezervasyonlari
             WHERE durum = 'Hazır' AND son_alma_zamani >= NOW()) >= v_gecerli,
        'T14: süresi geçmemiş Hazır rezervasyonlara dokunulmamalı';

    ASSERT sp_rezervasyon_kapat() = 0, 'T14: ikinci çalıştırma 0 döndürmeli';
    RAISE NOTICE 'T14 OK: % rezervasyon kapatıldı', v_beklenen;
END $$;
ROLLBACK;

-- T15: Süresi dolan rezervasyonun nüshası, o kitabı bekleyen birine geçer
BEGIN;
DO $$
DECLARE
    v_kitap INTEGER;
    v_kopya INTEGER;
    v_sahip INTEGER;
    v_eski  INTEGER;
    v_uye   INTEGER;
    v_yeni  INTEGER;
BEGIN
    SELECT kitap_rezervasyon_id, kitap_id, ayrilan_kopya_id, uye_id
      INTO v_eski, v_kitap, v_kopya, v_sahip
      FROM Kitap_Rezervasyonlari
     WHERE durum = 'Hazır' AND son_alma_zamani < NOW()
     ORDER BY kitap_rezervasyon_id
     LIMIT 1;
    ASSERT v_eski IS NOT NULL, 'T15: örnek veri eksik (süresi geçmiş Hazır rezervasyon yok)';

    -- Bu kitabı henüz beklemeyen başka bir üye sıraya girsin
    SELECT u.uye_id INTO v_uye
      FROM Uyeler u
     WHERE u.uye_id <> v_sahip
       AND NOT EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari x
                        WHERE x.uye_id = u.uye_id AND x.kitap_id = v_kitap
                          AND x.durum IN ('Beklemede', 'Hazır'))
     ORDER BY u.uye_id
     LIMIT 1;
    ASSERT v_uye IS NOT NULL, 'T15: sıraya girecek başka üye bulunamadı';

    INSERT INTO Kitap_Rezervasyonlari (uye_id, kitap_id)
    VALUES (v_uye, v_kitap)
    RETURNING kitap_rezervasyon_id INTO v_yeni;

    PERFORM sp_rezervasyon_kapat();

    ASSERT (SELECT durum FROM Kitap_Rezervasyonlari WHERE kitap_rezervasyon_id = v_eski) = 'Süresi Doldu',
        'T15: eski rezervasyon Süresi Doldu olmalı';
    ASSERT EXISTS (SELECT 1 FROM Kitap_Rezervasyonlari
                    WHERE kitap_id = v_kitap AND durum = 'Hazır'
                      AND ayrilan_kopya_id = v_kopya AND son_alma_zamani > NOW()),
        'T15: nüsha sıradaki bekleyene Hazır olarak geçmeli';
    ASSERT (SELECT durum FROM Kitap_Kopyalari WHERE kopya_id = v_kopya) = 'Rezerve',
        'T15: nüsha Rezerve kalmalı';
    RAISE NOTICE 'T15 OK: nüsha sıradaki bekleyene geçti';
END $$;
ROLLBACK;


-- ============================================================
-- E) Veritabanı kuralları (yordamlardan bağımsız, doğrudan INSERT)
-- ============================================================

-- T16: Bir nüsha aynı anda iki açık ödünçte olamaz
BEGIN;
DO $$
BEGIN
    PERFORM pg_temp.t_hata_bekle(
        'INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, son_teslim_tarihi) '
        'SELECT uye_id, kopya_id, veren_personel_id, CURRENT_DATE + 1 '
        'FROM Odunc_Islemleri WHERE teslim_edildigi_tarih IS NULL ORDER BY odunc_id LIMIT 1',
        'ux_kopya_tek_acik_odunc');
    RAISE NOTICE 'T16 OK: aynı nüsha iki açık ödünçte olamaz';
END $$;
ROLLBACK;

-- T17: Teslim tarihi dolu ama durum "İade Edildi" değilse kayıt reddedilir
BEGIN;
DO $$
BEGIN
    PERFORM pg_temp.t_hata_bekle(
        'INSERT INTO Odunc_Islemleri (uye_id, kopya_id, veren_personel_id, son_teslim_tarihi, teslim_edildigi_tarih) '
        'SELECT uye_id, kopya_id, veren_personel_id, CURRENT_DATE + 1, CURRENT_DATE '
        'FROM Odunc_Islemleri ORDER BY odunc_id LIMIT 1',
        'ck_odunc_iade_tutarli');
    RAISE NOTICE 'T17 OK: tutarsız iade kaydı reddedildi';
END $$;
ROLLBACK;


\echo
\echo '=== TÜM TESTLER GEÇTİ (BAG-12) ==='
