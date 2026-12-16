# Kısıt test matrisi: Modül 1

Tüm testler `tests/modul1/negatif_modul1.sql` içindedir. Hepsi hatalı veriyi gönderir ve beklenen hata koduyla reddedilmesini bekler. Olumlu testler `BAG-1_test.sql` ve `BAG-3_test.sql` içindedir.

| Tablo | Kısıt | Tür | Beklenen hata | Test | Durum |
|---|---|---|---|---|---|
| Uyelik_Tipleri | tip_adi | UNIQUE | 23505 | tip_adi tekrar | ✅ |
| Uyelik_Tipleri | max_kitap_hakki > 0 | CHECK | 23514 | max_kitap_hakki = 0 | ✅ |
| Uyelik_Tipleri | max_odunc_gun > 0 | CHECK | 23514 | max_odunc_gun = 0 | ✅ |
| Uyelik_Tipleri | max_uzatma_sayisi >= 0 | CHECK | 23514 | max_uzatma_sayisi < 0 | ✅ |
| Uyelik_Tipleri | max_rezervasyon_saat > 0 | CHECK | 23514 | max_rezervasyon_saat = 0 | ✅ |
| Uyelik_Tipleri | gunluk_ceza_tutari >= 0 | CHECK | 23514 | gunluk_ceza_tutari < 0 | ✅ |
| Subeler | sube_adi | UNIQUE | 23505 | sube_adi tekrar | ✅ |
| Subeler | kapanis_saati > acilis_saati | CHECK | 23514 | kapanis <= acilis | ✅ |
| Roller | rol_adi | UNIQUE | 23505 | rol_adi tekrar | ✅ |
| Uyeler | eposta | UNIQUE | 23505 | uye eposta tekrar | ✅ |
| Uyeler | durum değer listesi | CHECK | 23514 | uye durum gecersiz | ✅ |
| Uyeler | uyelik_bitis_tarihi >= kayit_tarihi | CHECK | 23514 | uyelik bitis < kayit | ✅ |
| Uyeler | eposta, sifre_hash | NOT NULL | 23502 | uye eposta / sifre_hash bos | ✅ |
| Uyeler | uyelik_tipi_id | FK | 23503 | uye: olmayan tip | ✅ |
| Uyeler | kayit_sube_id | FK | 23503 | uye: olmayan sube | ✅ |
| Uyelik_Tipleri | Uyeler kullanıyorsa silinemez | RESTRICT | 23503 | kullanilan uyelik tipi silinemez | ✅ |
| Personel | eposta | UNIQUE | 23505 | personel eposta tekrar | ✅ |
| Personel | durum değer listesi | CHECK | 23514 | personel durum gecersiz | ✅ |
| Personel | personel_id <> ust_personel_id | CHECK | 23514 | personel kendi ustu | ✅ |
| Personel | rol_id | NOT NULL | 23502 | personel rol bos | ✅ |
| Personel | rol_id | FK | 23503 | personel: olmayan rol | ✅ |
| Personel | sube_id | FK | 23503 | personel: olmayan sube | ✅ |
| Personel | ust_personel_id | FK | 23503 | personel: olmayan ust | ✅ |
| Roller | Personel kullanıyorsa silinemez | RESTRICT | 23503 | kullanilan rol silinemez | ✅ |
| Subeler | Personel kullanıyorsa silinemez | RESTRICT | 23503 | personeli olan sube silinemez | ✅ |
| Kutuphane_Kartlari | barkod_no | UNIQUE | 23505 | kart barkod tekrar | ✅ |
| Kutuphane_Kartlari | üye başına tek aktif kart | KISMİ UNIQUE | 23505 | ikinci aktif kart | ✅ |
| Kutuphane_Kartlari | durum değer listesi | CHECK | 23514 | kart durum gecersiz | ✅ |
| Kutuphane_Kartlari | gecerlilik_bitis >= verilme_tarihi | CHECK | 23514 | kart bitis < verilme | ✅ |
| Kutuphane_Kartlari | barkod_no | NOT NULL | 23502 | kart barkod bos | ✅ |
| Kutuphane_Kartlari | uye_id | FK | 23503 | kart: olmayan uye | ✅ |
| Bildirimler | tur değer listesi | CHECK | 23514 | bildirim tur gecersiz | ✅ |
| Bildirimler | kanal değer listesi | CHECK | 23514 | bildirim kanal gecersiz | ✅ |
| Bildirimler | mesaj | NOT NULL | 23502 | bildirim mesaj bos | ✅ |
| Bildirimler | uye_id | FK | 23503 | bildirim: olmayan uye | ✅ |
| Denetim_Loglari | islem_turu değer listesi | CHECK | 23514 | log islem_turu gecersiz | ✅ |
| Denetim_Loglari | personel_id | FK | 23503 | log: olmayan personel | ✅ |
| Personel | Logu varsa silinemez | RESTRICT | 23503 | logu olan personel silinemez | ✅ |
| Denetim_Loglari | güncelleme yasağı (tetikleyici) | TRIGGER | P0001 | log guncellenemez | ✅ |
| Denetim_Loglari | silme yasağı (tetikleyici) | TRIGGER | P0001 | log silinemez | ✅ |

Testsiz kısıt kalmadı. Anahtar (PRIMARY KEY) tekrarı ayrıca test edilmedi; kimlik sütunları otomatik üretilir.

# Kısıt test matrisi: Modül 2

Testler `tests/modul2/negatif_modul2.sql` içindedir.

| Tablo | Kısıt | Tür | Beklenen hata | Test | Durum |
|---|---|---|---|---|---|
| Yayinevleri | yayinevi_adi | UNIQUE, NOT NULL | 23505, 23502 | yayinevi adi tekrar / bos | ✅ |
| Kategoriler | (ust_kategori_id, kategori_adi), kök adı | UNIQUE | 23505 | alt / kok kategori adi tekrar | ✅ |
| Kategoriler | kendi üstü olamaz | CHECK | 23514 | kategori kendi ustu | ✅ |
| Kategoriler | kategori_adi | NOT NULL | 23502 | kategori adi bos | ✅ |
| Kategoriler | ust_kategori_id | FK, RESTRICT | 23503 | olmayan ust kategori / alt kategorili silinemez | ✅ |
| Yazarlar | olum_yili >= dogum_yili | CHECK | 23514 | olum yili < dogum yili | ✅ |
| Yazarlar | ad, soyad | NOT NULL | 23502 | yazar adi / soyadi bos | ✅ |
| Kitaplar | isbn | UNIQUE | 23505 | isbn tekrar | ✅ |
| Kitaplar | basim_yili, sayfa_sayisi, baski_no | CHECK | 23514 | basim yili / sayfa / baski testleri | ✅ |
| Kitaplar | kitap_adi, yayinevi_id, kategori_id | NOT NULL | 23502 | kitap ... bos | ✅ |
| Kitaplar | yayinevi_id, kategori_id | FK, RESTRICT | 23503 | olmayan / kitapli silinemez | ✅ |
| Kitap_Yazar | (kitap_id, yazar_id) | PK, NOT NULL | 23505, 23502 | kitap-yazar tekrar / bos | ✅ |
| Kitap_Yazar | yazar_sirasi, katki_turu | CHECK | 23514 | yazar sirasi 0 / katki turu gecersiz | ✅ |
| Kitap_Yazar | kitap_id, yazar_id | FK, RESTRICT | 23503 | olmayan kitap-yazar / kitapli yazar silinemez | ✅ |
| Raflar | (sube_id, raf_kodu) | UNIQUE | 23505 | ayni subede raf kodu tekrar | ✅ |
| Raflar | uq_raf_id_sube | UNIQUE | yapı kontrolü | bilesik UNIQUE | ✅ |
| Raflar | kapasite > 0 | CHECK | 23514 | raf kapasitesi 0 | ✅ |
| Raflar | sube_id, raf_kodu | NOT NULL | 23502 | raf sube / kodu bos | ✅ |
| Raflar | sube_id | FK, RESTRICT | 23503 | raf olmayan sube / rafli sube silinemez | ✅ |
| Kitap_Kopyalari | barkod | UNIQUE | 23505 | barkod tekrar | ✅ |
| Kitap_Kopyalari | uq_kopya_id_kitap | UNIQUE | yapı kontrolü | bilesik UNIQUE | ✅ |
| Kitap_Kopyalari | durum, edinme_turu, fiyat | CHECK | 23514 | durum / edinme / fiyat testleri | ✅ |
| Kitap_Kopyalari | kitap_id, sube_id, barkod, durum | NOT NULL | 23502 | nusha ... bos | ✅ |
| Kitap_Kopyalari | kitap_id, sube_id | FK, RESTRICT | 23503 | olmayan / nushali silinemez | ✅ |
| Kitap_Kopyalari | (raf_id, sube_id) | bileşik FK, RESTRICT | 23503 | olmayan raf / farkli subenin rafi / nushali raf | ✅ |
# Kısıt test matrisi: Modül 3

Tüm testler `tests/modul3/negatif_modul3.sql` içindedir. Hepsi hatalı veriyi gönderir ve beklenen hata koduyla reddedilmesini bekler.

| Tablo | Kısıt | Tür | Beklenen hata | Test | Durum |
|---|---|---|---|---|---|
| Odunc_Islemleri | aynı kopya için tek açık ödünç (ux_kopya_tek_acik_odunc) | KISMİ UNIQUE | 23505 | ayni kopya icin ikinci acik odunc | ✅ |
| Odunc_Islemleri | durum değer listesi | CHECK | 23514 | odunc durum gecersiz | ✅ |
| Odunc_Islemleri | iade tarihi ile durum tutarlı | CHECK | 23514 | teslim tarihi dolu ama durum Aktif / durum Iade Edildi ama teslim tarihi bos | ✅ |
| Odunc_Islemleri | son_teslim_tarihi >= odunc_tarihi | CHECK | 23514 | son teslim < odunc tarihi | ✅ |
| Odunc_Islemleri | uzatma_sayisi >= 0 | CHECK | 23514 | uzatma_sayisi < 0 | ✅ |
| Odunc_Islemleri | uye_id, kopya_id, veren_personel_id, son_teslim_tarihi | NOT NULL | 23502 | odunc uye_id / kopya_id / veren personel / son_teslim_tarihi bos | ✅ |
| Odunc_Islemleri | uye_id, kopya_id, veren ve teslim alan personel | FK | 23503 | odunc: olmayan uye / kopya / veren personel / teslim alan personel | ✅ |
| Odunc_Islemleri | Ceza kullanıyorsa silinemez | FK (NO ACTION) | 23503 | cezasi olan odunc silinemez | ✅ |
| Odunc_Uzatmalar | yeni_son_tarih > eski_son_tarih | CHECK | 23514 | uzatma yeni tarih = eski tarih / yeni tarih < eski tarih | ✅ |
| Odunc_Uzatmalar | eski_son_tarih | NOT NULL | 23502 | uzatma eski_son_tarih bos | ✅ |
| Odunc_Uzatmalar | odunc_id, personel_id | FK | 23503 | uzatma: olmayan odunc / personel | ✅ |
| Hasar_Kayitlari | tazminat_tutari >= 0 | CHECK | 23514 | hasar tazminat < 0 | ✅ |
| Hasar_Kayitlari | hasar_turu değer listesi | CHECK | 23514 | hasar_turu gecersiz | ✅ |
| Hasar_Kayitlari | hasar_turu | NOT NULL | 23502 | hasar_turu bos | ✅ |
| Hasar_Kayitlari | kopya_id, personel_id | FK | 23503 | hasar: olmayan kopya / personel | ✅ |
| Hasar_Kayitlari | (odunc_id, kopya_id) ödünçle eşleşmeli | BİLEŞİK FK | 23503 | hasar: odunc baska kopyaya ait (bilesik FK) | ✅ |
| Cezalar | ödünç başına tek gecikme cezası (ux_tek_gecikme_cezasi) | KISMİ UNIQUE | 23505 | ayni odunc icin ikinci gecikme cezasi | ✅ |
| Cezalar | ceza_turu değer listesi | CHECK | 23514 | ceza_turu gecersiz | ✅ |
| Cezalar | toplam_tutar >= 0 | CHECK | 23514 | ceza toplam_tutar < 0 | ✅ |
| Cezalar | gecikme_gun >= 0 | CHECK | 23514 | gecikme_gun < 0 | ✅ |
| Cezalar | tür ve alan tutarlılığı (Gecikme: gün > 0, hasar yok; Hasar/Kayıp: hasar_id dolu) | CHECK | 23514 | gecikme_gun = 0 / bos; gecikme cezasina hasar baglanamaz; hasar cezasi hasar_id olmadan | ✅ |
| Cezalar | odeme_durumu değer listesi | CHECK | 23514 | odeme_durumu gecersiz | ✅ |
| Cezalar | son_odeme_tarihi >= olusma_tarihi | CHECK | 23514 | son_odeme_tarihi < olusma_tarihi | ✅ |
| Cezalar | toplam_tutar | NOT NULL | 23502 | ceza toplam_tutar bos | ✅ |
| Cezalar | odunc_id | FK | 23503 | ceza: olmayan odunc | ✅ |
| Cezalar | (hasar_id, odunc_id) hasarla eşleşmeli | BİLEŞİK FK | 23503 | ceza: baska oduncun hasari (bilesik FK) | ✅ |
| Cezalar | Ödemesi varsa silinemez | FK (NO ACTION) | 23503 | odemesi olan ceza silinemez | ✅ |
| Ceza_Odemeleri | makbuz_no | UNIQUE | 23505 | makbuz_no tekrar | ✅ |
| Ceza_Odemeleri | tutar > 0 | CHECK | 23514 | odeme tutari = 0 / < 0 | ✅ |
| Ceza_Odemeleri | odeme_yontemi değer listesi | CHECK | 23514 | odeme_yontemi gecersiz | ✅ |
| Ceza_Odemeleri | makbuz_no | NOT NULL | 23502 | odeme makbuz_no bos | ✅ |
| Ceza_Odemeleri | ceza_id, personel_id | FK | 23503 | odeme: olmayan ceza / personel | ✅ |
| Kitap_Rezervasyonlari | üye başına kitap için tek aktif rezervasyon (ux_rezervasyon_tek_aktif) | KISMİ UNIQUE | 23505 | ayni uye ayni kitap ikinci aktif rezervasyon | ✅ |
| Kitap_Rezervasyonlari | durum değer listesi | CHECK | 23514 | rezervasyon durum gecersiz | ✅ |
| Kitap_Rezervasyonlari | Hazır ise kopya ve son alma zamanı dolu; Beklemede ise boş | CHECK | 23514 | Hazir ama kopya bos / son_alma_zamani bos; Beklemede ama kopya dolu | ✅ |
| Kitap_Rezervasyonlari | uye_id, kitap_id | FK | 23503 | rezervasyon: olmayan uye / kitap | ✅ |
| Kitap_Rezervasyonlari | (ayrilan_kopya_id, kitap_id) kopyayla eşleşmeli | BİLEŞİK FK | 23503 | rezervasyon: ayrilan kopya baska kitaba ait (bilesik FK) | ✅ |

Testsiz kısıt kalmadı. Anahtar (PRIMARY KEY) ve `(odunc_id, kopya_id)` benzersizliği ayrıca test edilmedi; kimlik sütunları otomatik üretilir (GENERATED ALWAYS).
