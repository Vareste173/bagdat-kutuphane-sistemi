-- BAG-1: Modül 1 (kullanıcı, rol, yetki, kart, bildirim, denetim) tabloları. Kaynak: docs/er.dbml
-- Tekrar çalıştırılabilir: eski görünümler/tablolar silinip yeniden kurulur.
-- DİKKAT: CASCADE, diğer modüllerin bu tablolara bağlı yabancı anahtarlarını da kaldırır.
--
-- Kullanıcı / Rol / Yetki yapısı:
--   Kullanicilar  : sistemdeki herkes (üye, personel, yazar) tek tabloda; kişinin kim olduğunu rol_id belirler.
--   Roller        : 1 Yönetici (Admin), 2 Kütüphaneci, 3 Görevli (ikisi de personel türü), 4 Yazar, 5 Üye, 6 Kullanıcı.
--   Yetkiler      : Create, Read, Update, Delete.
--   Rol_Yetkileri : hangi rol hangi yetkiye sahip (çoka çok).
-- Eski adlar (Uyeler, Personel, Yazarlar) Kullanicilar'a rol süzgeciyle bakan görünümlerdir; mevcut sorgular ve
-- yordamlar çalışmaya devam eder. Görünümlerin gösterdiği rol numaraları: Personel = 1,2,3; Yazar = 4; Üye = 5.

-- Önceki sürümde bu üç ad tablo, bundan sonra görünümdür: hangisi varsa uygun komutla silinir.
DO $$
DECLARE ad TEXT; tur "char";
BEGIN
    FOREACH ad IN ARRAY ARRAY['v_kullanici_yetkileri', 'uyeler', 'personel', 'yazarlar'] LOOP
        SELECT relkind INTO tur FROM pg_class
         WHERE oid = to_regclass('public.' || ad);
        IF tur = 'v' THEN EXECUTE format('DROP VIEW %I CASCADE', ad);
        ELSIF tur = 'r' THEN EXECUTE format('DROP TABLE %I CASCADE', ad);
        END IF;
    END LOOP;
END $$;

DROP TABLE IF EXISTS Denetim_Loglari, Bildirimler, Kutuphane_Kartlari, Rol_Yetkileri, Yetkiler,
                     Kullanicilar, Roller, Subeler, Uyelik_Tipleri CASCADE;

-- Üyelik kuralları kodda değil veride dursun diye.
CREATE TABLE Uyelik_Tipleri (
    uyelik_tipi_id       serial PRIMARY KEY,
    tip_adi              varchar(50)  NOT NULL UNIQUE,
    max_kitap_hakki      int          NOT NULL CHECK (max_kitap_hakki > 0),
    max_odunc_gun        int          NOT NULL CHECK (max_odunc_gun > 0),
    max_uzatma_sayisi    int          NOT NULL DEFAULT 1 CHECK (max_uzatma_sayisi >= 0),
    max_rezervasyon_saat int          NOT NULL DEFAULT 4 CHECK (max_rezervasyon_saat > 0),
    gunluk_ceza_tutari   decimal(6,2) NOT NULL DEFAULT 0 CHECK (gunluk_ceza_tutari >= 0)
);

-- Kütüphane şubeleri; personel, raf ve salonlar bir şubeye bağlıdır.
CREATE TABLE Subeler (
    sube_id        serial PRIMARY KEY,
    sube_adi       varchar(100) NOT NULL UNIQUE,
    sehir          varchar(50),
    adres          varchar(255),
    telefon        varchar(20),
    acilis_saati   time,
    kapanis_saati  time,
    aktif_mi       boolean NOT NULL DEFAULT true,
    CHECK (kapanis_saati > acilis_saati)
);

-- Kullanıcı rolleri (Admin, Personel türleri, Yazar, Üye, Kullanıcı).
CREATE TABLE Roller (
    rol_id            serial PRIMARY KEY,
    rol_adi           varchar(50) NOT NULL UNIQUE,
    yetki_aciklamasi  varchar(255)
);

-- Yetkiler: Create, Read, Update, Delete.
CREATE TABLE Yetkiler (
    yetki_id    serial PRIMARY KEY,
    yetki_adi   varchar(20) NOT NULL UNIQUE,
    aciklama    varchar(255)
);

-- Rol-yetki eşlemesi (çoka çok ilişkiyi çözen ara tablo). Rol ya da yetki silinirse eşleme de gider.
CREATE TABLE Rol_Yetkileri (
    rol_id    int NOT NULL REFERENCES Roller   ON DELETE CASCADE,
    yetki_id  int NOT NULL REFERENCES Yetkiler ON DELETE CASCADE,
    PRIMARY KEY (rol_id, yetki_id)
);

-- Sistemdeki herkes: üye, personel, yazar. Rol, kişinin türünü belirler; türe özgü alanlar boş olabilir.
-- Rol silinemez (RESTRICT); şube kullanılıyorsa personel için silinemez, üye için bağ boşalır (SET NULL);
-- üst personel silinirse bağ boşalır.
-- DİKKAT: aşağıdaki kısıtlardaki rol numaraları (1,2,3 personel; 4 yazar; 5 üye) Roller tablosundaki sıraya bağlıdır.
CREATE TABLE Kullanicilar (
    kullanici_id         serial PRIMARY KEY,
    rol_id               int NOT NULL REFERENCES Roller ON DELETE RESTRICT,
    ad                   varchar(50)  NOT NULL,
    soyad                varchar(50)  NOT NULL,
    eposta               varchar(100) UNIQUE,      -- yazarlar için boş olabilir (hesapları yoktur)
    telefon              varchar(20),
    sifre_hash           varchar(255),             -- yazarlar için boş olabilir
    durum                varchar(15)  NOT NULL DEFAULT 'Aktif',
    kayit_tarihi         date NOT NULL DEFAULT current_date,
    -- Üyeye özgü alanlar
    uyelik_tipi_id       int REFERENCES Uyelik_Tipleri ON DELETE RESTRICT,
    kayit_sube_id        int REFERENCES Subeler ON DELETE SET NULL,
    dogum_tarihi         date,
    uyelik_bitis_tarihi  date,
    -- Personele özgü alanlar
    sube_id              int REFERENCES Subeler ON DELETE RESTRICT,
    ust_personel_id      int REFERENCES Kullanicilar ON DELETE SET NULL,
    ise_baslama_tarihi   date,
    -- Yazara özgü alanlar
    dogum_yili           int,
    olum_yili            int,
    uyruk                varchar(50),
    biyografi            text,
    CONSTRAINT ck_kullanici_uyelik_tarihi  CHECK (uyelik_bitis_tarihi >= kayit_tarihi),
    CONSTRAINT ck_kullanici_kendi_ustu     CHECK (kullanici_id <> ust_personel_id),
    CONSTRAINT ck_kullanici_yazar_yillari  CHECK (olum_yili IS NULL OR dogum_yili IS NULL OR olum_yili >= dogum_yili),
    -- Durum listesi türe göre değişir: personel Aktif/İzinli/Ayrıldı, diğerleri Aktif/Askıda/Kapalı.
    CONSTRAINT ck_kullanici_durum CHECK (
        (rol_id IN (1, 2, 3) AND durum IN ('Aktif', 'İzinli', 'Ayrıldı'))
     OR (rol_id NOT IN (1, 2, 3) AND durum IN ('Aktif', 'Askıda', 'Kapalı'))),
    -- Yazar dışındakiler giriş yapabilir: e-posta ve şifre özeti zorunlu.
    CONSTRAINT ck_kullanici_hesap          CHECK (rol_id = 4 OR (eposta IS NOT NULL AND sifre_hash IS NOT NULL)),
    CONSTRAINT ck_kullanici_uye_alani      CHECK (rol_id <> 5 OR uyelik_tipi_id IS NOT NULL),
    CONSTRAINT ck_kullanici_personel_alani CHECK (rol_id NOT IN (1, 2, 3) OR sube_id IS NOT NULL)
);

-- Üyenin kartları (kayıp/iptal geçmişi dahil). Tek aktif kart kuralı BAG-3'te.
-- Kart üyesiz anlamsız olduğu için üyeyle birlikte silinir (CASCADE).
CREATE TABLE Kutuphane_Kartlari (
    kart_id           serial PRIMARY KEY,
    uye_id            int NOT NULL REFERENCES Kullanicilar ON DELETE CASCADE,
    barkod_no         varchar(30) NOT NULL UNIQUE,
    verilme_tarihi    date NOT NULL,
    gecerlilik_bitis  date,
    durum             varchar(15) NOT NULL DEFAULT 'Aktif'
                      CHECK (durum IN ('Aktif', 'Kayıp', 'İptal')),
    CHECK (gecerlilik_bitis >= verilme_tarihi)
);

-- Üyeye gönderilen mesajlar; üyeyle birlikte silinir (CASCADE).
CREATE TABLE Bildirimler (
    bildirim_id       serial PRIMARY KEY,
    uye_id            int NOT NULL REFERENCES Kullanicilar ON DELETE CASCADE,
    tur               varchar(30) NOT NULL
                      CHECK (tur IN ('İade Hatırlatma', 'Rezervasyon Hazır', 'Ceza',
                                     'Etkinlik', 'Ödül', 'Genel')),
    baslik            varchar(100),
    mesaj             varchar(500) NOT NULL,
    kanal             varchar(10) CHECK (kanal IN ('E-posta', 'SMS', 'Uygulama')),
    olusturma_zamani  timestamp NOT NULL DEFAULT now(),
    okundu_mu         boolean NOT NULL DEFAULT false
);

-- Kritik değişikliklerin izi. Logu olan personel silinemez (RESTRICT), iz korunur.
CREATE TABLE Denetim_Loglari (
    log_id        bigserial PRIMARY KEY,
    personel_id   int REFERENCES Kullanicilar ON DELETE RESTRICT,  -- sistem işlemiyse boş
    tablo_adi     varchar(60) NOT NULL,
    kayit_id      int,
    islem_turu    varchar(10) NOT NULL CHECK (islem_turu IN ('INSERT', 'UPDATE', 'DELETE')),
    eski_deger    text,
    yeni_deger    text,
    islem_zamani  timestamp NOT NULL DEFAULT now(),
    ip_adresi     varchar(45)
);

-- ---------------------------------------------------------------------
-- Eski adlarla çalışan görünümler (Kullanicilar'a rol süzgeciyle bakar).
-- Basit görünümlerdir: INSERT, UPDATE ve DELETE doğrudan Kullanicilar'a yansır.
-- Görünüm sütunlarının varsayılanı: Uyeler.rol_id = 5, Yazarlar.rol_id = 4 (Personel'de rol açıkça verilir).
-- ---------------------------------------------------------------------
CREATE VIEW Uyeler AS
SELECT kullanici_id AS uye_id, uyelik_tipi_id, kayit_sube_id, ad, soyad, eposta, telefon, dogum_tarihi,
       sifre_hash, kayit_tarihi, uyelik_bitis_tarihi, durum, rol_id
  FROM Kullanicilar
 WHERE rol_id = 5;
ALTER VIEW Uyeler ALTER COLUMN rol_id SET DEFAULT 5;

CREATE VIEW Personel AS
SELECT kullanici_id AS personel_id, rol_id, sube_id, ust_personel_id, ad, soyad, eposta, telefon,
       sifre_hash, ise_baslama_tarihi, durum
  FROM Kullanicilar
 WHERE rol_id IN (1, 2, 3);

CREATE VIEW Yazarlar AS
SELECT kullanici_id AS yazar_id, ad, soyad, dogum_yili, olum_yili, uyruk, biyografi, rol_id
  FROM Kullanicilar
 WHERE rol_id = 4;
ALTER VIEW Yazarlar ALTER COLUMN rol_id SET DEFAULT 4;

-- Kimin hangi yetkiye sahip olduğunu gösterir (kullanıcı -> rol -> yetki).
CREATE VIEW v_kullanici_yetkileri AS
SELECT k.kullanici_id, k.ad, k.soyad, r.rol_adi, y.yetki_adi
  FROM Kullanicilar k
  JOIN Roller r         ON r.rol_id = k.rol_id
  JOIN Rol_Yetkileri ry ON ry.rol_id = r.rol_id
  JOIN Yetkiler y       ON y.yetki_id = ry.yetki_id;
