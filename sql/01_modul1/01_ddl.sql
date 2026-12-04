-- BAG-1: Modül 1 (üyelik, personel, sistem) tabloları. Kaynak: docs/er.dbml
-- Tekrar çalıştırılabilir: tablolar silinip yeniden kurulur.
-- DİKKAT: CASCADE, diğer modüllerin bu tablolara bağlı yabancı anahtarlarını da kaldırır.

DROP TABLE IF EXISTS Denetim_Loglari, Bildirimler, Kutuphane_Kartlari, Personel,
                     Uyeler, Roller, Subeler, Uyelik_Tipleri CASCADE;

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

-- Personelin görev ve yetki grubu.
CREATE TABLE Roller (
    rol_id            serial PRIMARY KEY,
    rol_adi           varchar(50) NOT NULL UNIQUE,
    yetki_aciklamasi  varchar(255)
);

-- Kütüphaneden yararlanan kişiler.
-- Üyelik tipi kullanılıyorsa silinemez (RESTRICT); şube silinirse üye kalır (SET NULL).
CREATE TABLE Uyeler (
    uye_id               serial PRIMARY KEY,
    uyelik_tipi_id       int NOT NULL REFERENCES Uyelik_Tipleri ON DELETE RESTRICT,
    kayit_sube_id        int REFERENCES Subeler ON DELETE SET NULL,
    ad                   varchar(50)  NOT NULL,
    soyad                varchar(50)  NOT NULL,
    eposta               varchar(100) NOT NULL UNIQUE,
    telefon              varchar(20),
    dogum_tarihi         date,
    sifre_hash           varchar(255) NOT NULL,
    kayit_tarihi         date NOT NULL DEFAULT current_date,
    uyelik_bitis_tarihi  date,
    durum                varchar(15) NOT NULL DEFAULT 'Aktif'
                         CHECK (durum IN ('Aktif', 'Askıda', 'Kapalı')),
    CHECK (uyelik_bitis_tarihi >= kayit_tarihi)
);

-- Kütüphanede çalışanlar; ust_personel_id hiyerarşiyi kurar.
-- Rol ve şube kullanılıyorsa silinemez; üst personel silinirse bağ boşalır.
CREATE TABLE Personel (
    personel_id         serial PRIMARY KEY,
    rol_id              int NOT NULL REFERENCES Roller ON DELETE RESTRICT,
    sube_id             int NOT NULL REFERENCES Subeler ON DELETE RESTRICT,
    ust_personel_id     int REFERENCES Personel ON DELETE SET NULL,
    ad                  varchar(50)  NOT NULL,
    soyad               varchar(50)  NOT NULL,
    eposta              varchar(100) NOT NULL UNIQUE,
    telefon             varchar(20),
    sifre_hash          varchar(255) NOT NULL,
    ise_baslama_tarihi  date,
    durum               varchar(15) NOT NULL DEFAULT 'Aktif'
                        CHECK (durum IN ('Aktif', 'İzinli', 'Ayrıldı')),
    CHECK (personel_id <> ust_personel_id)
);

-- Üyenin kartları (kayıp/iptal geçmişi dahil). Tek aktif kart kuralı BAG-3'te.
-- Kart üyesiz anlamsız olduğu için üyeyle birlikte silinir (CASCADE).
CREATE TABLE Kutuphane_Kartlari (
    kart_id           serial PRIMARY KEY,
    uye_id            int NOT NULL REFERENCES Uyeler ON DELETE CASCADE,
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
    uye_id            int NOT NULL REFERENCES Uyeler ON DELETE CASCADE,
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
    personel_id   int REFERENCES Personel ON DELETE RESTRICT,  -- sistem işlemiyse boş
    tablo_adi     varchar(60) NOT NULL,
    kayit_id      int,
    islem_turu    varchar(10) NOT NULL CHECK (islem_turu IN ('INSERT', 'UPDATE', 'DELETE')),
    eski_deger    text,
    yeni_deger    text,
    islem_zamani  timestamp NOT NULL DEFAULT now(),
    ip_adresi     varchar(45)
);
