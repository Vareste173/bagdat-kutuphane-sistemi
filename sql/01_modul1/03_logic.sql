-- BAG-3: Tek aktif kart kuralı, denetim tetikleyicisi ve kullanıcı rolü kontrolleri. Tekrar çalıştırılabilir.
SET client_encoding = 'UTF8';

-- 1) Bir üyenin aynı anda yalnızca bir 'Aktif' kartı olabilir.
--    WHERE sayesinde kayıp ve iptal kartlar sayılmaz (kısmi benzersiz indeks).
CREATE UNIQUE INDEX IF NOT EXISTS ux_kart_tek_aktif
    ON Kutuphane_Kartlari (uye_id)
    WHERE durum = 'Aktif';

-- 2) Personel ve Uyelik_Tipleri değişikliklerini Denetim_Loglari'na yazar.
--    İşlemi yapan personel ve IP, oturum değişkenlerinden okunur:
--      SET bagdat.personel_id = '51';   (personel artık Kullanicilar numarasını taşır)
--      SET bagdat.ip_adresi  = '10.0.0.5';
--    Tetikleyici argümanları: 1) anahtar sütun adı, 2) (isteğe bağlı) logda görünecek tablo adı.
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
        COALESCE(TG_ARGV[1], TG_TABLE_NAME),
        (COALESCE(yeni, eski) ->> TG_ARGV[0])::int,   -- TG_ARGV[0]: anahtar sütunun adı
        TG_OP,
        eski::text,
        yeni::text,
        COALESCE(NULLIF(current_setting('bagdat.ip_adresi', true), ''), host(inet_client_addr()))
    );
    RETURN NULL;  -- AFTER tetikleyicisinde dönüş değeri kullanılmaz
END $$;

-- Eski tetikleyici adları (varsa) kaldırılır.
DROP TRIGGER IF EXISTS trg_personel_denetim ON Kullanicilar;

-- Personel (rol 1, 2, 3) kayıtlarındaki her ekleme, güncelleme ve silme izlensin.
-- Kullanicilar tek tablo olduğu için üç olay ayrı tetikleyicidir; WHEN yalnızca personel satırlarını seçer.
-- Logda tablo adı "personel" görünür.
CREATE OR REPLACE TRIGGER trg_personel_denetim_ekle
    AFTER INSERT ON Kullanicilar
    FOR EACH ROW WHEN (NEW.rol_id IN (1, 2, 3))
    EXECUTE FUNCTION fn_denetim_yaz('kullanici_id', 'personel');
CREATE OR REPLACE TRIGGER trg_personel_denetim_guncelle
    AFTER UPDATE ON Kullanicilar
    FOR EACH ROW WHEN (OLD.rol_id IN (1, 2, 3) OR NEW.rol_id IN (1, 2, 3))
    EXECUTE FUNCTION fn_denetim_yaz('kullanici_id', 'personel');
CREATE OR REPLACE TRIGGER trg_personel_denetim_sil
    AFTER DELETE ON Kullanicilar
    FOR EACH ROW WHEN (OLD.rol_id IN (1, 2, 3))
    EXECUTE FUNCTION fn_denetim_yaz('kullanici_id', 'personel');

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

-- 4) Kullanıcı rolü kontrolü: çocuk tablolardaki kişi sütunları tek tablo olan Kullanicilar'ı gösterdiği için,
--    bağlanan kişinin doğru türde olması (üye, personel ya da yazar) bu tetikleyiciyle denetlenir.
--    Olmayan kullanıcıyı yabancı anahtar zaten reddeder (23503); yanlış türü bu tetikleyici reddeder (23514).
CREATE OR REPLACE FUNCTION fn_rol_kontrol() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_kolon  text  := TG_ARGV[0];
    v_roller int[] := string_to_array(TG_ARGV[1], ',')::int[];
    v_id     int;
    v_rol    int;
BEGIN
    EXECUTE format('SELECT ($1).%I', v_kolon) INTO v_id USING NEW;
    IF v_id IS NULL THEN RETURN NEW; END IF;

    SELECT rol_id INTO v_rol FROM Kullanicilar WHERE kullanici_id = v_id;
    IF NOT FOUND THEN RETURN NEW; END IF;   -- olmayan kullanıcıyı yabancı anahtar reddeder

    IF NOT (v_rol = ANY (v_roller)) THEN
        RAISE EXCEPTION '%.% sütunu rol numarası (%) olan bir kullanıcıya bağlanmalı; kullanıcı % için rol_id = %',
            TG_TABLE_NAME, v_kolon, TG_ARGV[1], v_id, v_rol
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;

-- Tablo, sütun, izin verilen roller: 5 = Üye, 1,2,3 = Personel, 4 = Yazar. Olmayan tablo atlanır (modül kurulu değilse).
DO $$
DECLARE r record;
BEGIN
    FOR r IN SELECT * FROM (VALUES
        ('kutuphane_kartlari',     'uye_id',                  '5'),
        ('bildirimler',            'uye_id',                  '5'),
        ('odunc_islemleri',        'uye_id',                  '5'),
        ('kitap_rezervasyonlari',  'uye_id',                  '5'),
        ('masa_rezervasyonlari',   'uye_id',                  '5'),
        ('etkinlik_katilimcilari', 'uye_id',                  '5'),
        ('okuma_istatistikleri',   'uye_id',                  '5'),
        ('denetim_loglari',        'personel_id',             '1,2,3'),
        ('odunc_islemleri',        'veren_personel_id',       '1,2,3'),
        ('odunc_islemleri',        'teslim_alan_personel_id', '1,2,3'),
        ('odunc_uzatmalar',        'personel_id',             '1,2,3'),
        ('hasar_kayitlari',        'personel_id',             '1,2,3'),
        ('ceza_odemeleri',         'personel_id',             '1,2,3'),
        ('etkinlikler',            'olusturan_personel_id',   '1,2,3'),
        ('kitap_yazar',            'yazar_id',                '4')
    ) AS v(tablo, kolon, roller)
    LOOP
        IF to_regclass('public.' || r.tablo) IS NOT NULL THEN
            EXECUTE format(
                'CREATE OR REPLACE TRIGGER %I BEFORE INSERT OR UPDATE OF %I ON %I FOR EACH ROW EXECUTE FUNCTION fn_rol_kontrol(%L, %L)',
                'trg_rol_' || r.tablo || '_' || r.kolon, r.kolon, r.tablo, r.kolon, r.roller);
        ELSE
            RAISE NOTICE 'rol kontrolü atlandı (tablo yok): %', r.tablo;
        END IF;
    END LOOP;
END $$;
