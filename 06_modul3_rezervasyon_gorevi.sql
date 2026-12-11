-- ============================================================
-- BAĞDAT — Modül 3: Rezervasyon kapatma görevi            [BAG-12]
--
-- sp_rezervasyon_kapat([saat]) -> kapatılan rezervasyon sayısı
--
-- Ne yapar?
--   'Hazır' olup son_alma_zamani geçmiş rezervasyonları 'Süresi Doldu'
--   yapar. Ayrılmış nüshayı:
--     * aynı kitap için sırada bekleyen (Beklemede) biri varsa ona verir
--       (rezervasyon 'Hazır', yeni süre = şimdi + saat; nüsha 'Rezerve' kalır)
--     * yoksa rafa koyar ('Rafta')
--   Art arda çalıştırılması zararsızdır: kapatacak bir şey yoksa 0 döner.
--
-- ÖNKOŞUL: 03_modul3_tablolar.sql ve (tutarlılık için) 05_modul3_yordamlar.sql
--
-- KİLİT SIRASI: önce nüsha, sonra rezervasyon. sp_odunc_ver ve sp_iade_al
-- da aynı sırayı izler; böylece iki işlem birbirini kilitleyip takılmaz.
-- ============================================================

CREATE OR REPLACE FUNCTION sp_rezervasyon_kapat(
    p_rezervasyon_saat INTEGER DEFAULT 48
) RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    r          RECORD;
    v_degisen  INTEGER;
    v_sonraki  INTEGER;
    v_kapanan  INTEGER := 0;
BEGIN
    IF p_rezervasyon_saat IS NULL OR p_rezervasyon_saat <= 0 THEN
        RAISE EXCEPTION 'Rezervasyon bekleme süresi 0''dan büyük olmalı';
    END IF;

    -- Adaylar: süresi geçmiş Hazır rezervasyonlar (en eskiden başla)
    FOR r IN
        SELECT kitap_rezervasyon_id, kitap_id, ayrilan_kopya_id
          FROM Kitap_Rezervasyonlari
         WHERE durum = 'Hazır'
           AND son_alma_zamani < NOW()
         ORDER BY son_alma_zamani, kitap_rezervasyon_id
    LOOP
        -- 1) Önce nüshayı kilitle
        PERFORM 1
           FROM Kitap_Kopyalari
          WHERE kopya_id = r.ayrilan_kopya_id
            FOR UPDATE;

        -- 2) Rezervasyonu kapat. Bu arada üye kitabı aldıysa ya da başka
        --    biri kapattıysa satır artık uymaz; o zaman atla.
        UPDATE Kitap_Rezervasyonlari
           SET durum = 'Süresi Doldu'
         WHERE kitap_rezervasyon_id = r.kitap_rezervasyon_id
           AND durum = 'Hazır'
           AND son_alma_zamani < NOW();
        GET DIAGNOSTICS v_degisen = ROW_COUNT;
        IF v_degisen = 0 THEN
            CONTINUE;
        END IF;
        v_kapanan := v_kapanan + 1;

        -- 3) Nüshayı sıradaki bekleyene ver, yoksa rafa koy
        SELECT kitap_rezervasyon_id INTO v_sonraki
          FROM Kitap_Rezervasyonlari
         WHERE kitap_id = r.kitap_id
           AND durum = 'Beklemede'
         ORDER BY talep_zamani, kitap_rezervasyon_id
         LIMIT 1
           FOR UPDATE;

        IF v_sonraki IS NOT NULL THEN
            UPDATE Kitap_Rezervasyonlari
               SET durum            = 'Hazır',
                   ayrilan_kopya_id = r.ayrilan_kopya_id,
                   son_alma_zamani  = NOW() + make_interval(hours => p_rezervasyon_saat)
             WHERE kitap_rezervasyon_id = v_sonraki;
            -- nüsha zaten 'Rezerve', öyle kalır
        ELSE
            UPDATE Kitap_Kopyalari
               SET durum = 'Rafta'
             WHERE kopya_id = r.ayrilan_kopya_id
               AND durum = 'Rezerve';
        END IF;
    END LOOP;

    RETURN v_kapanan;
END;
$$;


-- ============================================================
-- ZAMANLAMA: görev periyodik olarak kendiliğinden çalışır (ekip kararı)
--
-- Bu fonksiyon kendi kendine çalışmaz; bir alarm saati gerekir. Dönem
-- projesinde alarm olarak WINDOWS GÖREV ZAMANLAYICI kullanılır: her 15
-- dakikada bir rezervasyon_kapat.bat dosyasını çalıştırır; o da bu
-- fonksiyonu çağırır ve sonucu bir günlük (log) dosyasına yazar.
-- (Gerçek bir sunucuda aynı işi pg_cron eklentisi ya da cron yapardı.)
--
-- Alarm ancak bilgisayar AÇIKKEN, oturum AÇIKKEN ve Docker Desktop
-- ÇALIŞIRKEN işler.
--
-- KURULUM (Windows CMD):
--   1) rezervasyon_kapat.bat dosyasını C:\Users\hp\ klasörüne koy
--      (depoya girmez; kapsayıcı ve veritabanı adları bu bilgisayara özel)
--   2) Alarmı kur:
--        schtasks /Create /SC MINUTE /MO 15 /TN "BagdatRezervasyonKapat" /TR "C:\Users\hp\rezervasyon_kapat.bat"
--   3) Hemen denemek için:
--        schtasks /Run /TN "BagdatRezervasyonKapat"
--      Sonuç: C:\Users\hp\rezervasyon_kapat.log dosyasına yazılır
--      (her çalışmada tarih satırı ve kapatılan sayı).
--
-- YÖNETİM:
--   Durdur (testler/sunum öncesi):  schtasks /Change /TN "BagdatRezervasyonKapat" /DISABLE
--   Yeniden aç:                     schtasks /Change /TN "BagdatRezervasyonKapat" /ENABLE
--   Tamamen sil:                    schtasks /Delete /TN "BagdatRezervasyonKapat" /F
--
-- DİKKAT: Alarm süresi geçmiş Hazır rezervasyonları GERÇEKTEN kapatır.
-- BAG-12_test.sql'deki T14 ve T15 bu tür bir rezervasyon ister; alarm
-- açıkken testler başarısız olabilir. Testleri çalıştırmadan önce alarmı
-- DURDUR ve örnek veriyi yeniden yükle (04_modul3_ornek_veri.sql).
--
-- ELLE ÇALIŞTIRMA (sunumda göstermek için):
--   SELECT sp_rezervasyon_kapat();     -- kapatılan sayıyı döndürür
-- ============================================================
