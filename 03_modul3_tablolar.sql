-- ============================================================
-- BAĞDAT — Modül 3: Dolaşım (tablolar / DDL)            [BAG-9]
-- Kaynak: er.dbml (ER şeması v2)
--
-- ÖNKOŞUL (bu dosyadan ÖNCE kurulmuş olmalı):
--   Modül 1: Uyeler, Personel
--   Modül 2: Kitaplar, Kitap_Kopyalari
--   Kitap_Kopyalari üzerinde UNIQUE (kopya_id, kitap_id) olmalı
--   (Kitap_Rezervasyonlari bileşik yabancı anahtarının hedefi).
--
-- KURULUM SIRASI (bir tablo, bağlandığı tablodan sonra kurulur):
--   1. Odunc_Islemleri
--   2. Odunc_Uzatmalar
--   3. Kitap_Rezervasyonlari
--   4. Hasar_Kayitlari
--   5. Cezalar
--   6. Ceza_Odemeleri
-- ============================================================

-- Baştan kurmak gerekirse (DİKKAT: Modül 3 verilerini siler!):
-- DROP TABLE IF EXISTS Ceza_Odemeleri, Cezalar, Hasar_Kayitlari,
--                      Kitap_Rezervasyonlari, Odunc_Uzatmalar, Odunc_Islemleri CASCADE;


-- ------------------------------------------------------------
-- 1) Odunc_Islemleri: kim, hangi nüshayı, ne zaman aldı?
-- ------------------------------------------------------------
CREATE TABLE Odunc_Islemleri (
    odunc_id                INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uye_id                  INTEGER     NOT NULL REFERENCES Uyeler (uye_id),
    kopya_id                INTEGER     NOT NULL REFERENCES Kitap_Kopyalari (kopya_id),
    veren_personel_id       INTEGER     NOT NULL REFERENCES Personel (personel_id),
    teslim_alan_personel_id INTEGER     REFERENCES Personel (personel_id),
    odunc_tarihi            DATE        NOT NULL DEFAULT CURRENT_DATE,
    son_teslim_tarihi       DATE        NOT NULL,
    teslim_edildigi_tarih   DATE,
    uzatma_sayisi           INTEGER     NOT NULL DEFAULT 0,
    durum                   VARCHAR(15) NOT NULL DEFAULT 'Aktif',

    CONSTRAINT ck_odunc_son_teslim
        CHECK (son_teslim_tarihi >= odunc_tarihi),
    CONSTRAINT ck_odunc_uzatma
        CHECK (uzatma_sayisi >= 0),
    CONSTRAINT ck_odunc_durum
        CHECK (durum IN ('Aktif', 'İade Edildi', 'Gecikmiş', 'Kayıp')),
    -- "İade Edildi" ise teslim tarihi dolu olmalı; değilse boş olmalı
    CONSTRAINT ck_odunc_iade_tutarli
        CHECK ((durum = 'İade Edildi') = (teslim_edildigi_tarih IS NOT NULL)),
    -- Hasar_Kayitlari'nın bileşik yabancı anahtarı için hedef
    CONSTRAINT uq_odunc_odunc_kopya
        UNIQUE (odunc_id, kopya_id)
);

-- Bir nüshanın aynı anda yalnızca BİR açık (iade edilmemiş) ödünç kaydı olabilir
CREATE UNIQUE INDEX ux_kopya_tek_acik_odunc
    ON Odunc_Islemleri (kopya_id)
    WHERE teslim_edildigi_tarih IS NULL;


-- ------------------------------------------------------------
-- 2) Odunc_Uzatmalar: süre uzatma geçmişi
-- ------------------------------------------------------------
CREATE TABLE Odunc_Uzatmalar (
    uzatma_id       INTEGER   GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    odunc_id        INTEGER   NOT NULL REFERENCES Odunc_Islemleri (odunc_id),
    personel_id     INTEGER   REFERENCES Personel (personel_id),   -- üye kendisi yaptıysa boş
    eski_son_tarih  DATE      NOT NULL,
    yeni_son_tarih  DATE      NOT NULL,
    uzatma_zamani   TIMESTAMP NOT NULL DEFAULT NOW(),

    CONSTRAINT ck_uzatma_tarih
        CHECK (yeni_son_tarih > eski_son_tarih)
);


-- ------------------------------------------------------------
-- 3) Kitap_Rezervasyonlari: başkasında olan kitap için sıra
--    (sıra = talep_zamani sırası; ayrı sira_no sütunu yok)
-- ------------------------------------------------------------
CREATE TABLE Kitap_Rezervasyonlari (
    kitap_rezervasyon_id INTEGER     GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uye_id               INTEGER     NOT NULL REFERENCES Uyeler (uye_id),
    kitap_id             INTEGER     NOT NULL REFERENCES Kitaplar (kitap_id),
    ayrilan_kopya_id     INTEGER,
    talep_zamani         TIMESTAMP   NOT NULL DEFAULT NOW(),
    durum                VARCHAR(15) NOT NULL DEFAULT 'Beklemede',
    son_alma_zamani      TIMESTAMP,   -- 'Hazır' olduktan sonra alınması gereken son an

    CONSTRAINT ck_rez_durum
        CHECK (durum IN ('Beklemede', 'Hazır', 'Teslim Alındı', 'İptal', 'Süresi Doldu')),
    -- 'Hazır'     => kopya ve son alma zamanı DOLU
    -- 'Beklemede' => ikisi de BOŞ
    -- diğer durumlar serbest
    CONSTRAINT ck_rez_durum_alanlar
        CHECK (
               (durum = 'Hazır'     AND ayrilan_kopya_id IS NOT NULL AND son_alma_zamani IS NOT NULL)
            OR (durum = 'Beklemede' AND ayrilan_kopya_id IS NULL     AND son_alma_zamani IS NULL)
            OR (durum IN ('Teslim Alındı', 'İptal', 'Süresi Doldu'))
        ),
    -- Ayrılan kopya, gerçekten İSTENEN kitabın kopyası olmalı
    CONSTRAINT fk_rez_kopya_kitap
        FOREIGN KEY (ayrilan_kopya_id, kitap_id)
        REFERENCES Kitap_Kopyalari (kopya_id, kitap_id)
);

-- Aynı üye, aynı kitap için aynı anda yalnızca BİR aktif rezervasyon yapabilir
CREATE UNIQUE INDEX ux_rezervasyon_tek_aktif
    ON Kitap_Rezervasyonlari (uye_id, kitap_id)
    WHERE durum IN ('Beklemede', 'Hazır');


-- ------------------------------------------------------------
-- 4) Hasar_Kayitlari: yırtık, ıslak, kayıp... (para için TEK KAYNAK)
-- ------------------------------------------------------------
CREATE TABLE Hasar_Kayitlari (
    hasar_id        INTEGER      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    kopya_id        INTEGER      NOT NULL REFERENCES Kitap_Kopyalari (kopya_id),
    odunc_id        INTEGER,     -- raf kontrolünde bulunduysa boş
    personel_id     INTEGER      NOT NULL REFERENCES Personel (personel_id),
    hasar_turu      VARCHAR(20)  NOT NULL,
    aciklama        VARCHAR(500),
    tespit_tarihi   DATE         NOT NULL DEFAULT CURRENT_DATE,
    tazminat_tutari DECIMAL(8,2) NOT NULL DEFAULT 0,

    CONSTRAINT ck_hasar_turu
        CHECK (hasar_turu IN ('Yırtık', 'Islak', 'Yazı/Çizim', 'Eksik Sayfa', 'Kayıp')),
    CONSTRAINT ck_hasar_tazminat
        CHECK (tazminat_tutari >= 0),
    -- Hasarın bağlı olduğu ödünç kaydı, AYNI kopyaya ait olmalı
    -- (odunc_id boşsa PostgreSQL bu kontrolü atlar: MATCH SIMPLE)
    CONSTRAINT fk_hasar_odunc_kopya
        FOREIGN KEY (odunc_id, kopya_id)
        REFERENCES Odunc_Islemleri (odunc_id, kopya_id),
    -- Cezalar'ın bileşik yabancı anahtarı için hedef
    CONSTRAINT uq_hasar_hasar_odunc
        UNIQUE (hasar_id, odunc_id)
);


-- ------------------------------------------------------------
-- 5) Cezalar: gecikme / hasar / kayıp cezası
-- ------------------------------------------------------------
CREATE TABLE Cezalar (
    ceza_id          INTEGER      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    odunc_id         INTEGER      NOT NULL REFERENCES Odunc_Islemleri (odunc_id),
    hasar_id         INTEGER,
    ceza_turu        VARCHAR(15)  NOT NULL,
    gecikme_gun      INTEGER,
    toplam_tutar     DECIMAL(8,2) NOT NULL,
    olusma_tarihi    DATE         NOT NULL DEFAULT CURRENT_DATE,
    son_odeme_tarihi DATE,
    odeme_durumu     VARCHAR(15)  NOT NULL DEFAULT 'Ödenmedi',

    CONSTRAINT ck_ceza_turu
        CHECK (ceza_turu IN ('Gecikme', 'Hasar', 'Kayıp')),
    CONSTRAINT ck_ceza_gecikme_gun
        CHECK (gecikme_gun >= 0),
    CONSTRAINT ck_ceza_tutar
        CHECK (toplam_tutar >= 0),
    CONSTRAINT ck_ceza_son_odeme
        CHECK (son_odeme_tarihi >= olusma_tarihi),
    CONSTRAINT ck_ceza_odeme_durumu
        CHECK (odeme_durumu IN ('Ödenmedi', 'Kısmi', 'Ödendi', 'Affedildi')),
    -- 'Gecikme'       => hasar_id BOŞ, gecikme_gun > 0
    -- 'Hasar'/'Kayıp' => hasar_id DOLU
    CONSTRAINT ck_ceza_tur_alanlar
        CHECK (
               (ceza_turu = 'Gecikme' AND hasar_id IS NULL
                                      AND gecikme_gun IS NOT NULL AND gecikme_gun > 0)
            OR (ceza_turu IN ('Hasar', 'Kayıp') AND hasar_id IS NOT NULL)
        ),
    -- Cezadaki hasar kaydı, AYNI ödünç işlemine ait olmalı
    CONSTRAINT fk_ceza_hasar_odunc
        FOREIGN KEY (hasar_id, odunc_id)
        REFERENCES Hasar_Kayitlari (hasar_id, odunc_id)
);

-- Bir ödünç işlemi için yalnızca BİR gecikme cezası olabilir
CREATE UNIQUE INDEX ux_tek_gecikme_cezasi
    ON Cezalar (odunc_id)
    WHERE ceza_turu = 'Gecikme';


-- ------------------------------------------------------------
-- 6) Ceza_Odemeleri: cezaya yapılan ödemeler
-- ------------------------------------------------------------
CREATE TABLE Ceza_Odemeleri (
    odeme_id      INTEGER      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ceza_id       INTEGER      NOT NULL REFERENCES Cezalar (ceza_id),
    personel_id   INTEGER      REFERENCES Personel (personel_id),  -- online ödemede boş
    tutar         DECIMAL(8,2) NOT NULL,
    odeme_yontemi VARCHAR(15)  NOT NULL,
    makbuz_no     VARCHAR(30)  NOT NULL UNIQUE,
    odeme_zamani  TIMESTAMP    NOT NULL DEFAULT NOW(),

    CONSTRAINT ck_odeme_tutar
        CHECK (tutar > 0),
    CONSTRAINT ck_odeme_yontemi
        CHECK (odeme_yontemi IN ('Nakit', 'Kart', 'Havale', 'Online'))
);
