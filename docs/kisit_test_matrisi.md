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
