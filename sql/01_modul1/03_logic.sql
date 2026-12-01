-- BAG-3: Tek aktif kart kuralı ve denetim tetikleyicisi. Tekrar çalıştırılabilir.
SET client_encoding = 'UTF8';

-- 1) Bir üyenin aynı anda yalnızca bir 'Aktif' kartı olabilir.
--    WHERE sayesinde kayıp ve iptal kartlar sayılmaz (kısmi benzersiz indeks).
CREATE UNIQUE INDEX IF NOT EXISTS ux_kart_tek_aktif
    ON Kutuphane_Kartlari (uye_id)
    WHERE durum = 'Aktif';

-- 2) Personel ve Uyelik_Tipleri değişikliklerini Denetim_Loglari'na yazar.
--    İşlemi yapan personel ve IP, oturum değişkenlerinden okunur:
--      SET bagdat.personel_id = '1';
--      SET bagdat.ip_adresi  = '10.0.0.5';
CREATE OR REPLACE FUNCTION fn_denetim_yaz() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    eski jsonb;
    yeni jsonb;
BEGIN
    -- OLD: değişmeden önceki satır, NEW: sonraki satır. Şifre özeti loga yazılmaz.
    IF TG_OP <> 'INSERT' THEN eski := to_jsonb(OLD) - 'sifre_hash'; END IF;
    IF TG_OP <> 'DELETE' THEN yeni := to_jsonb(NEW) - 'sifre_hash'; END IF;

    INSERT INTO Denetim_Loglari
        (personel_id, tablo_adi, kayit_id, islem_turu, eski_deger, yeni_deger, ip_adresi)
    VALUES (
        NULLIF(current_setting('bagdat.personel_id', true), '')::int,
        TG_TABLE_NAME,
        (COALESCE(yeni, eski) ->> TG_ARGV[0])::int,   -- TG_ARGV[0]: anahtar sütunun adı
        TG_OP,
        eski::text,
        yeni::text,
        COALESCE(NULLIF(current_setting('bagdat.ip_adresi', true), ''), host(inet_client_addr()))
    );
    RETURN NULL;  -- AFTER tetikleyicisinde dönüş değeri kullanılmaz
END $$;

-- Personel kayıtlarındaki her ekleme, güncelleme ve silme izlensin.
CREATE OR REPLACE TRIGGER trg_personel_denetim
    AFTER INSERT OR UPDATE OR DELETE ON Personel
    FOR EACH ROW EXECUTE FUNCTION fn_denetim_yaz('personel_id');

-- Üyelik kuralları (süre, ceza tutarı vb.) değişiklikleri izlensin.
CREATE OR REPLACE TRIGGER trg_uyelik_tipi_denetim
    AFTER INSERT OR UPDATE OR DELETE ON Uyelik_Tipleri
    FOR EACH ROW EXECUTE FUNCTION fn_denetim_yaz('uyelik_tipi_id');

-- 3) Loglar sonradan değiştirilemesin ve silinemesin (er.dbml notu).
CREATE OR REPLACE FUNCTION fn_log_koru() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'Denetim kayıtları değiştirilemez veya silinemez';
END $$;

CREATE OR REPLACE TRIGGER trg_log_koru
    BEFORE UPDATE OR DELETE ON Denetim_Loglari
    FOR EACH ROW EXECUTE FUNCTION fn_log_koru();
