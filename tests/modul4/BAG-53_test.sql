-- BAGDAT-53: Modül 4 negatif testleri.
-- Önkoşul: Modül 1 tabloları ve Modül 4 DDL, seed, logic dosyaları kurulmuş olmalı.
-- Çalıştırma: psql -d bagdat -v ON_ERROR_STOP=1 -f tests/modul4/BAG-53_test.sql
\set ON_ERROR_STOP on

BEGIN;

CREATE OR REPLACE FUNCTION pg_temp.t_hata_bekle(
    p_sql TEXT,
    p_sqlstate TEXT,
    p_test_adi TEXT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_sqlstate TEXT;
    v_mesaj TEXT;
BEGIN
    BEGIN
        EXECUTE p_sql;
    EXCEPTION WHEN OTHERS THEN
        v_sqlstate := SQLSTATE;
        v_mesaj := SQLERRM;
    END;

    IF v_sqlstate IS NULL THEN
        RAISE EXCEPTION 'TEST BASARISIZ: % hata vermeden tamamlandı', p_test_adi;
    END IF;

    IF v_sqlstate <> p_sqlstate THEN
        RAISE EXCEPTION
            'TEST BASARISIZ: % için SQLSTATE % bekleniyordu; gelen %: %',
            p_test_adi, p_sqlstate, v_sqlstate, v_mesaj;
    END IF;

    RAISE NOTICE 'OK: % beklenen hatayı üretti (%)', p_test_adi, v_sqlstate;
END;
$$;

DO $$
DECLARE
    v_uye INTEGER;
    v_ikinci_uye INTEGER;
    v_uye_durumu VARCHAR(15);
    v_uyelik_bitis DATE;
    v_sube INTEGER;
    v_baska_sube INTEGER;
    v_personel INTEGER;
    v_salon INTEGER;
    v_salon_kapasitesi INTEGER;
    v_masa INTEGER;
    v_baska_masa INTEGER;
    v_etkinlik INTEGER;
    v_iptal_etkinlik INTEGER;
    v_istatistik INTEGER;
    v_baslangic TIMESTAMP := TIMESTAMP '2099-01-03 10:00:00';
    v_yil INTEGER := EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER + 1000;
BEGIN
    SELECT uye_id, durum, uyelik_bitis_tarihi
      INTO STRICT v_uye, v_uye_durumu, v_uyelik_bitis
      FROM Uyeler
     WHERE durum = 'Aktif'
        AND kayit_tarihi <= CURRENT_DATE - 1
       AND (uyelik_bitis_tarihi IS NULL OR uyelik_bitis_tarihi >= CURRENT_DATE)
     ORDER BY uye_id
     LIMIT 1;

    SELECT uye_id INTO STRICT v_ikinci_uye
      FROM Uyeler
     WHERE durum = 'Aktif'
       AND uye_id <> v_uye
       AND (uyelik_bitis_tarihi IS NULL OR uyelik_bitis_tarihi >= CURRENT_DATE)
     ORDER BY uye_id
     LIMIT 1;

    SELECT s.sube_id, s.salon_id, s.kapasite, m.masa_id
      INTO STRICT v_sube, v_salon, v_salon_kapasitesi, v_masa
      FROM Calisma_Salonlari s
      JOIN Masalar m ON m.salon_id = s.salon_id
     WHERE s.kapasite >= 2
       AND m.durum = 'Aktif'
     ORDER BY s.salon_id, m.masa_id
     LIMIT 1;

    SELECT masa_id INTO STRICT v_baska_masa
      FROM Masalar
     WHERE durum = 'Aktif'
       AND masa_id <> v_masa
     ORDER BY masa_id
     LIMIT 1;

    SELECT personel_id INTO STRICT v_personel
      FROM Personel
     WHERE sube_id = v_sube
     ORDER BY personel_id
     LIMIT 1;

    SELECT sube_id INTO STRICT v_baska_sube
      FROM Subeler
     WHERE sube_id <> v_sube
     ORDER BY sube_id
     LIMIT 1;

    -- T01: Başlangıç ve bitiş aynı olamaz.
    PERFORM pg_temp.t_hata_bekle(
        format(
            'SELECT sp_masa_rezervasyon_olustur(%s, %s, %L::timestamp, %L::timestamp)',
            v_uye, v_masa, v_baslangic, v_baslangic
        ),
        'P0001',
        'sıfır süreli masa rezervasyonu'
    );

    -- T02: Olmayan üye rezervasyon yapamaz.
    PERFORM pg_temp.t_hata_bekle(
        format(
            'SELECT sp_masa_rezervasyon_olustur(2147483647, %s, %L::timestamp, %L::timestamp)',
            v_masa, v_baslangic, v_baslangic + INTERVAL '1 hour'
        ),
        'P0001',
        'olmayan üye ile masa rezervasyonu'
    );

    -- T03: Askıya alınmış üye rezervasyon yapamaz.
    UPDATE Uyeler SET durum = 'Askıda' WHERE uye_id = v_uye;
    PERFORM pg_temp.t_hata_bekle(
        format(
            'SELECT sp_masa_rezervasyon_olustur(%s, %s, %L::timestamp, %L::timestamp)',
            v_uye, v_masa, v_baslangic, v_baslangic + INTERVAL '1 hour'
        ),
        'P0001',
        'askıdaki üye ile masa rezervasyonu'
    );
    UPDATE Uyeler SET durum = v_uye_durumu WHERE uye_id = v_uye;

    -- T04: Süresi dolmuş üyelikle rezervasyon yapılamaz.
    UPDATE Uyeler
       SET uyelik_bitis_tarihi = CURRENT_DATE - 1
     WHERE uye_id = v_uye;
    PERFORM pg_temp.t_hata_bekle(
        format(
            'SELECT sp_masa_rezervasyon_olustur(%s, %s, %L::timestamp, %L::timestamp)',
            v_uye, v_masa, v_baslangic, v_baslangic + INTERVAL '1 hour'
        ),
        'P0001',
        'süresi dolmuş üyelikle masa rezervasyonu'
    );
    UPDATE Uyeler
       SET uyelik_bitis_tarihi = v_uyelik_bitis
     WHERE uye_id = v_uye;

    -- T05: Arızalı masa rezerve edilemez.
    UPDATE Masalar SET durum = 'Arızalı' WHERE masa_id = v_masa;
    PERFORM pg_temp.t_hata_bekle(
        format(
            'SELECT sp_masa_rezervasyon_olustur(%s, %s, %L::timestamp, %L::timestamp)',
            v_uye, v_masa, v_baslangic, v_baslangic + INTERVAL '1 hour'
        ),
        'P0001',
        'arızalı masa rezervasyonu'
    );
    UPDATE Masalar SET durum = 'Aktif' WHERE masa_id = v_masa;

    -- T06: Aynı üye aynı zaman aralığında ikinci bir masayı ayıramaz.
    PERFORM sp_masa_rezervasyon_olustur(
        v_uye, v_masa, v_baslangic, v_baslangic + INTERVAL '1 hour'
    );
    PERFORM pg_temp.t_hata_bekle(
        format(
            'SELECT sp_masa_rezervasyon_olustur(%s, %s, %L::timestamp, %L::timestamp)',
            v_uye, v_baska_masa, v_baslangic, v_baslangic + INTERVAL '1 hour'
        ),
        '23P01',
        'aynı üyenin çakışan ikinci rezervasyonu'
    );

    -- T07: Salon kapasitesi sıfır olamaz.
    PERFORM pg_temp.t_hata_bekle(
        format(
            'INSERT INTO Calisma_Salonlari (sube_id, salon_adi, kapasite) VALUES (%s, %L, 0)',
            v_sube, 'BAG-53-gecersiz-' || txid_current()
        ),
        '23514',
        'sıfır kapasiteli salon'
    );

    -- T08: Etkinliğin bitişi başlangıçtan sonra olmalıdır.
    PERFORM pg_temp.t_hata_bekle(
        format(
            'INSERT INTO Etkinlikler (sube_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani) VALUES (%s, %s, %L, %L::timestamp, %L::timestamp)',
            v_sube, v_personel, 'BAG-53-gecersiz-sure', v_baslangic, v_baslangic
        ),
        '23514',
        'sıfır süreli etkinlik'
    );

    -- T09: Etkinlik salonunun şubesi salonun kayıtlı şubesiyle eşleşmelidir.
    PERFORM pg_temp.t_hata_bekle(
        format(
            'INSERT INTO Etkinlikler (sube_id, salon_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani) VALUES (%s, %s, %s, %L, %L::timestamp, %L::timestamp)',
            v_baska_sube, v_salon, v_personel, 'BAG-53-gecersiz-sube',
            v_baslangic, v_baslangic + INTERVAL '1 hour'
        ),
        '23503',
        'başka şubeye bağlı salonla etkinlik'
    );

    -- T10: Salon kapasitesinden büyük kontenjan kabul edilmez.
    PERFORM pg_temp.t_hata_bekle(
        format(
            'INSERT INTO Etkinlikler (sube_id, salon_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani, kontenjan) VALUES (%s, %s, %s, %L, %L::timestamp, %L::timestamp, %s)',
            v_sube, v_salon, v_personel, 'BAG-53-kapasite-asimi',
            v_baslangic, v_baslangic + INTERVAL '1 hour', v_salon_kapasitesi + 1
        ),
        'P0001',
        'salon kapasitesini aşan etkinlik kontenjanı'
    );

    -- T11: Aynı salonda çakışan planlanmış etkinlik oluşturulamaz.
    INSERT INTO Etkinlikler (
        sube_id, salon_id, olusturan_personel_id, baslik,
        baslangic_zamani, bitis_zamani, kontenjan
    )
    VALUES (
        v_sube, v_salon, v_personel, 'BAG-53-cakisma-kontrol',
        v_baslangic, v_baslangic + INTERVAL '1 hour', 2
    )
    RETURNING etkinlik_id INTO v_etkinlik;

    PERFORM pg_temp.t_hata_bekle(
        format(
            'INSERT INTO Etkinlikler (sube_id, salon_id, olusturan_personel_id, baslik, baslangic_zamani, bitis_zamani, kontenjan) VALUES (%s, %s, %s, %L, %L::timestamp, %L::timestamp, 1)',
            v_sube, v_salon, v_personel, 'BAG-53-cakisan-etkinlik',
            v_baslangic + INTERVAL '30 minutes',
            v_baslangic + INTERVAL '90 minutes'
        ),
        '23P01',
        'aynı salonda çakışan etkinlik'
    );

    -- T12: Salon kapasitesi mevcut etkinlik kontenjanından küçük olamaz.
    PERFORM pg_temp.t_hata_bekle(
        format(
            'UPDATE Calisma_Salonlari SET kapasite = 1 WHERE salon_id = %s',
            v_salon
        ),
        'P0001',
        'etkinlik kontenjanından düşük salon kapasitesi'
    );

    -- T13: İptal edilmiş etkinliğe kayıt yapılamaz.
    INSERT INTO Etkinlikler (
        sube_id, olusturan_personel_id, baslik,
        baslangic_zamani, bitis_zamani, durum
    )
    VALUES (
        v_sube, v_personel, 'BAG-53-iptal-etkinlik',
        v_baslangic, v_baslangic + INTERVAL '1 hour', 'İptal'
    )
    RETURNING etkinlik_id INTO v_iptal_etkinlik;

    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_etkinlik_kayit_ol(%s, %s)', v_iptal_etkinlik, v_uye),
        'P0001',
        'iptal edilmiş etkinliğe kayıt'
    );

    -- T14: Askıya alınmış üye etkinliğe kaydolamaz.
    UPDATE Uyeler SET durum = 'Askıda' WHERE uye_id = v_uye;
    PERFORM pg_temp.t_hata_bekle(
        format('SELECT sp_etkinlik_kayit_ol(%s, %s)', v_etkinlik, v_uye),
        'P0001',
        'askıdaki üyenin etkinlik kaydı'
    );
    UPDATE Uyeler SET durum = v_uye_durumu WHERE uye_id = v_uye;

    -- T15: Negatif okuma sayısı kabul edilmez.
    PERFORM pg_temp.t_hata_bekle(
        format(
            'INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay, alinan_kitap_sayisi) VALUES (%s, %s, 1, -1)',
            v_uye, v_yil
        ),
        '23514',
        'negatif kitap sayısı içeren istatistik'
    );

    -- T16: Ay numarası 1-12 aralığında olmalıdır.
    PERFORM pg_temp.t_hata_bekle(
        'SELECT sp_aylik_istatistik_guncelle(2026, 13)',
        'P0001',
        'geçersiz ay numarasıyla istatistik güncelleme'
    );

    -- T17: Tanımlı olmayan ödül türü kaydedilemez.
    INSERT INTO Okuma_Istatistikleri (uye_id, yil, ay)
    VALUES (v_uye, v_yil, 1)
    ON CONFLICT (uye_id, yil, ay)
    DO UPDATE SET puan = EXCLUDED.puan
    RETURNING istatistik_id INTO v_istatistik;

    PERFORM pg_temp.t_hata_bekle(
        format(
            'INSERT INTO Ayin_Odulleri (istatistik_id, odul_turu, verilme_tarihi) VALUES (%s, %L, CURRENT_DATE)',
            v_istatistik, 'Bilinmeyen Ödül'
        ),
        '23514',
        'geçersiz ödül türü'
    );

    RAISE NOTICE 'TÜM BAGDAT-53 MODÜL 4 NEGATİF TESTLERİ GEÇTİ';
END;
$$;

ROLLBACK;
