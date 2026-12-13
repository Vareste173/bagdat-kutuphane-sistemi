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
