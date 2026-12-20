-- =====================================================================
-- BAG-13 | Modül 4: Çalışma alanları ve okuma teşviki DDL
-- Bağımlılık: Modül 1 tabloları (Subeler, Uyeler, Personel)
-- =====================================================================

DROP TABLE IF EXISTS Ayin_Odulleri CASCADE;
DROP TABLE IF EXISTS Okuma_Istatistikleri CASCADE;
DROP TABLE IF EXISTS Etkinlik_Katilimcilari CASCADE;
DROP TABLE IF EXISTS Etkinlikler CASCADE;
DROP TABLE IF EXISTS Masa_Rezervasyonlari CASCADE;
DROP TABLE IF EXISTS Masalar CASCADE;
DROP TABLE IF EXISTS Calisma_Salonlari CASCADE;

CREATE EXTENSION IF NOT EXISTS btree_gist;

-- Çalışma salonları
CREATE TABLE Calisma_Salonlari (
    salon_id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sube_id           INTEGER NOT NULL REFERENCES Subeler(sube_id) ON DELETE RESTRICT,
    salon_adi         VARCHAR(80) NOT NULL,
    kat               INTEGER,
    kapasite          INTEGER NOT NULL,
    sessiz_mi         BOOLEAN NOT NULL DEFAULT TRUE,
    grup_calismasi_mi BOOLEAN NOT NULL DEFAULT FALSE,
    durum             VARCHAR(15) NOT NULL DEFAULT 'Açık',

    CONSTRAINT ck_salon_kapasite CHECK (kapasite > 0),
    CONSTRAINT ck_salon_durum CHECK (durum IN ('Açık', 'Bakımda')),
    CONSTRAINT ck_salon_tipi CHECK (NOT (sessiz_mi AND grup_calismasi_mi)),
    CONSTRAINT uq_salon_sube UNIQUE (sube_id, salon_adi),
    CONSTRAINT uq_salon_id_sube UNIQUE (salon_id, sube_id)
);

-- Çalışma salonlarındaki masalar
CREATE TABLE Masalar (
    masa_id       INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    salon_id      INTEGER NOT NULL REFERENCES Calisma_Salonlari(salon_id) ON DELETE RESTRICT,
    masa_numarasi VARCHAR(10) NOT NULL,
    koltuk_sayisi INTEGER NOT NULL DEFAULT 1,
    priz_var_mi   BOOLEAN NOT NULL DEFAULT FALSE,
    durum         VARCHAR(15) NOT NULL DEFAULT 'Aktif',

    CONSTRAINT ck_masa_koltuk CHECK (koltuk_sayisi > 0),
    CONSTRAINT ck_masa_durum CHECK (durum IN ('Aktif', 'Arızalı')),
    CONSTRAINT uq_masa_salon UNIQUE (salon_id, masa_numarasi)
);

-- Masa rezervasyonları
CREATE TABLE Masa_Rezervasyonlari (
    rezervasyon_id  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uye_id          INTEGER NOT NULL REFERENCES Kullanicilar (kullanici_id) ON DELETE RESTRICT,
    masa_id         INTEGER NOT NULL REFERENCES Masalar(masa_id) ON DELETE RESTRICT,
    baslangic_saati TIMESTAMP NOT NULL,
    bitis_saati     TIMESTAMP NOT NULL,
    giris_zamani    TIMESTAMP,
    durum           VARCHAR(15) NOT NULL DEFAULT 'Aktif',

    CONSTRAINT ck_rez_sure CHECK (bitis_saati > baslangic_saati),
    CONSTRAINT ck_rez_durum
        CHECK (durum IN ('Aktif', 'Giriş Yapıldı', 'Tamamlandı', 'İptal', 'Gelmedi')),
    CONSTRAINT ck_rez_giris
        CHECK (durum <> 'Giriş Yapıldı' OR giris_zamani IS NOT NULL)
);

-- Aynı masaya çakışan rezervasyon yapılamaz
ALTER TABLE Masa_Rezervasyonlari
ADD CONSTRAINT ex_masa_rezervasyon_cakismaz
EXCLUDE USING gist (
    masa_id WITH =,
    tsrange(baslangic_saati, bitis_saati) WITH &&
)
WHERE (durum IN ('Aktif', 'Giriş Yapıldı'));

-- Aynı üye aynı saatlerde ikinci rezervasyon yapamaz
ALTER TABLE Masa_Rezervasyonlari
ADD CONSTRAINT ex_uye_rezervasyon_cakismaz
EXCLUDE USING gist (
    uye_id WITH =,
    tsrange(baslangic_saati, bitis_saati) WITH &&
)
WHERE (durum IN ('Aktif', 'Giriş Yapıldı'));

-- Etkinlikler
CREATE TABLE Etkinlikler (
    etkinlik_id           INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sube_id               INTEGER NOT NULL REFERENCES Subeler(sube_id) ON DELETE RESTRICT,
    salon_id              INTEGER,
    olusturan_personel_id INTEGER NOT NULL REFERENCES Kullanicilar (kullanici_id) ON DELETE RESTRICT,
    baslik                VARCHAR(150) NOT NULL,
    aciklama              TEXT,
    baslangic_zamani      TIMESTAMP NOT NULL,
    bitis_zamani          TIMESTAMP NOT NULL,
    kontenjan             INTEGER,
    durum                 VARCHAR(15) NOT NULL DEFAULT 'Planlandı',

    CONSTRAINT ck_etkinlik_sure CHECK (bitis_zamani > baslangic_zamani),
    CONSTRAINT ck_etkinlik_kontenjan CHECK (kontenjan IS NULL OR kontenjan > 0),
    CONSTRAINT ck_etkinlik_durum
        CHECK (durum IN ('Planlandı', 'Tamamlandı', 'İptal')),
    CONSTRAINT fk_etkinlik_salon_sube
        FOREIGN KEY (salon_id, sube_id)
        REFERENCES Calisma_Salonlari (salon_id, sube_id)
);

-- Aynı salonda aynı saatte ikinci etkinlik yapılamaz
ALTER TABLE Etkinlikler
ADD CONSTRAINT ex_salon_etkinlik_cakismaz
EXCLUDE USING gist (
    salon_id WITH =,
    tsrange(baslangic_zamani, bitis_zamani) WITH &&
)
WHERE (durum = 'Planlandı' AND salon_id IS NOT NULL);

-- Etkinlik kontenjanı salon kapasitesini ve mevcut kayıt sayısını aşamaz
CREATE OR REPLACE FUNCTION fn_etkinlik_kontenjan_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_kapasite INTEGER;
    v_kayit_sayisi INTEGER;
BEGIN
    IF NEW.salon_id IS NOT NULL AND NEW.kontenjan IS NOT NULL THEN
        SELECT kapasite
          INTO v_kapasite
          FROM Calisma_Salonlari
         WHERE salon_id = NEW.salon_id
           AND sube_id = NEW.sube_id;

        IF FOUND AND NEW.kontenjan > v_kapasite THEN
            RAISE EXCEPTION
                'Etkinlik kontenjanı salon kapasitesini aşamaz (% > %)',
                NEW.kontenjan, v_kapasite;
        END IF;
    END IF;

    IF TG_OP = 'UPDATE' AND NEW.kontenjan IS NOT NULL THEN
        SELECT COUNT(*)
          INTO v_kayit_sayisi
          FROM Etkinlik_Katilimcilari
         WHERE etkinlik_id = OLD.etkinlik_id
           AND durum = 'Kayıtlı';

        IF NEW.kontenjan < v_kayit_sayisi THEN
            RAISE EXCEPTION
                'Etkinlik kontenjanı mevcut kayıt sayısından küçük olamaz (% < %)',
                NEW.kontenjan, v_kayit_sayisi;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER tr_etkinlik_kontenjan_kontrol
BEFORE INSERT OR UPDATE OF salon_id, sube_id, kontenjan
ON Etkinlikler
FOR EACH ROW
EXECUTE FUNCTION fn_etkinlik_kontenjan_kontrol();

-- Salon kapasitesi azaltılırken mevcut etkinlik kontenjanlarını korur
CREATE OR REPLACE FUNCTION fn_salon_kapasite_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (
        SELECT 1
          FROM Etkinlikler
         WHERE salon_id = NEW.salon_id
           AND sube_id = NEW.sube_id
           AND kontenjan > NEW.kapasite
    ) THEN
        RAISE EXCEPTION
            'Salon kapasitesi mevcut bir etkinliğin kontenjanından küçük olamaz';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER tr_salon_kapasite_kontrol
BEFORE UPDATE OF kapasite
ON Calisma_Salonlari
FOR EACH ROW
EXECUTE FUNCTION fn_salon_kapasite_kontrol();

-- Etkinlik katılımcıları
CREATE TABLE Etkinlik_Katilimcilari (
    etkinlik_id  INTEGER NOT NULL REFERENCES Etkinlikler(etkinlik_id) ON DELETE CASCADE,
    uye_id       INTEGER NOT NULL REFERENCES Kullanicilar (kullanici_id) ON DELETE CASCADE,
    kayit_zamani TIMESTAMP NOT NULL DEFAULT NOW(),
    durum        VARCHAR(15) NOT NULL DEFAULT 'Kayıtlı',
    katildi_mi   BOOLEAN NOT NULL DEFAULT FALSE,

    CONSTRAINT ck_katilim_durum CHECK (durum IN ('Kayıtlı', 'İptal')),
    PRIMARY KEY (etkinlik_id, uye_id)
);

-- Eşzamanlı kayıt işlemlerinde etkinlik kontenjanını korur
CREATE OR REPLACE FUNCTION fn_etkinlik_katilim_kapasite_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_kontenjan INTEGER;
    v_etkinlik_durumu VARCHAR(15);
    v_kayit_sayisi INTEGER;
BEGIN
    IF NEW.durum = 'Kayıtlı' THEN
        SELECT kontenjan, durum
          INTO v_kontenjan, v_etkinlik_durumu
          FROM Etkinlikler
         WHERE etkinlik_id = NEW.etkinlik_id
           FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Etkinlik bulunamadı (etkinlik_id = %)', NEW.etkinlik_id;
        END IF;

        IF v_etkinlik_durumu <> 'Planlandı' THEN
            RAISE EXCEPTION 'Yalnızca planlanan etkinliğe kayıt yapılabilir';
        END IF;

        IF v_kontenjan IS NOT NULL THEN
            SELECT COUNT(*)
              INTO v_kayit_sayisi
              FROM Etkinlik_Katilimcilari
             WHERE etkinlik_id = NEW.etkinlik_id
               AND durum = 'Kayıtlı'
               AND (
                    -- INSERT: uyenin kendi mevcut kaydi ek kontenjan kullanmaz (tekrar kayit ON CONFLICT ile guncellenir)
                    (TG_OP = 'INSERT' AND uye_id <> NEW.uye_id)
                    -- UPDATE: guncellenen satirin kendisi sayilmaz
                    OR (TG_OP = 'UPDATE' AND (etkinlik_id <> OLD.etkinlik_id OR uye_id <> OLD.uye_id))
               );

            IF v_kayit_sayisi >= v_kontenjan THEN
                RAISE EXCEPTION 'Etkinlik kontenjanı dolmuştur (% / %)',
                    v_kayit_sayisi, v_kontenjan;
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER tr_etkinlik_katilim_kapasite_kontrol
BEFORE INSERT OR UPDATE OF etkinlik_id, durum
ON Etkinlik_Katilimcilari
FOR EACH ROW
EXECUTE FUNCTION fn_etkinlik_katilim_kapasite_kontrol();

-- Aylık okuma ve kullanım istatistikleri
CREATE TABLE Okuma_Istatistikleri (
    istatistik_id           INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uye_id                  INTEGER NOT NULL REFERENCES Kullanicilar (kullanici_id) ON DELETE CASCADE,
    yil                     INTEGER NOT NULL,
    ay                      INTEGER NOT NULL,
    alinan_kitap_sayisi     INTEGER NOT NULL DEFAULT 0,
    zamaninda_iade_sayisi   INTEGER NOT NULL DEFAULT 0,
    geciken_iade_sayisi     INTEGER NOT NULL DEFAULT 0,
    masa_kullanim_saati     DECIMAL(6,2) NOT NULL DEFAULT 0,
    etkinlik_katilim_sayisi INTEGER NOT NULL DEFAULT 0,
    puan                    INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT ck_istatistik_ay CHECK (ay BETWEEN 1 AND 12),
    CONSTRAINT ck_istatistik_yil CHECK (yil > 0),
    CONSTRAINT ck_kitap_sayisi CHECK (alinan_kitap_sayisi >= 0),
    CONSTRAINT ck_zamaninda_iade CHECK (zamaninda_iade_sayisi >= 0),
    CONSTRAINT ck_geciken_iade CHECK (geciken_iade_sayisi >= 0),
    CONSTRAINT ck_masa_kullanim CHECK (masa_kullanim_saati >= 0),
    CONSTRAINT ck_etkinlik_katilim CHECK (etkinlik_katilim_sayisi >= 0),
    CONSTRAINT uq_istatistik UNIQUE (uye_id, yil, ay)
);

-- Aylık ödül kayıtları
CREATE TABLE Ayin_Odulleri (
    odul_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    istatistik_id  INTEGER NOT NULL REFERENCES Okuma_Istatistikleri(istatistik_id) ON DELETE RESTRICT,
    odul_turu      VARCHAR(40) NOT NULL,
    verilme_tarihi DATE NOT NULL,
    aciklama       VARCHAR(255),

    CONSTRAINT ck_odul_turu
        CHECK (odul_turu IN (
            'Ayın Okuru',
            'En Düzenli Üye',
            'En Aktif Salon Kullanıcısı'
        )),
    CONSTRAINT uq_odul UNIQUE (istatistik_id, odul_turu)
);
