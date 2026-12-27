# Kısıt test matrisi: Modül 1

Tüm testler `tests/modul1/negatif_modul1.sql` içindedir. Hepsi hatalı veriyi gönderir ve beklenen hata koduyla reddedilmesini bekler. Olumlu testler `BAG-1_test.sql` ve `BAG-3_test.sql` içindedir.

**Kullanıcı–Rol–Yetki geçişi:** Uyeler, Personel ve Yazarlar artık ayrı tablo değil, `Kullanicilar` tablosunun rol filtreli görünümleridir. Testler bu adlarla yazıldığı için görünümler üzerinden `Kullanicilar` tablosunun kısıtlarını sınar; aşağıda kısıtlar tablonun gerçek adıyla yazılmıştır.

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
| Kullanicilar | eposta | UNIQUE | 23505 | uye eposta tekrar | ✅ |
| Kullanicilar | durum değer listesi (üye: Aktif, Askıda, Kapalı) | CHECK | 23514 | uye durum gecersiz | ✅ |
| Kullanicilar | uyelik_bitis_tarihi >= kayit_tarihi | CHECK | 23514 | uyelik bitis < kayit | ✅ |
| Kullanicilar | eposta ve sifre_hash dolu olmalı (Yazar rolü hariç) | CHECK | 23514 | uye eposta / sifre_hash bos | ✅ |
| Kullanicilar | uyelik_tipi_id | FK | 23503 | uye: olmayan tip | ✅ |
| Kullanicilar | kayit_sube_id | FK | 23503 | uye: olmayan sube | ✅ |
| Uyelik_Tipleri | Kullanicilar kullanıyorsa silinemez | RESTRICT | 23503 | kullanilan uyelik tipi silinemez | ✅ |
| Kullanicilar | eposta (personel kaydı için de aynı kısıt) | UNIQUE | 23505 | personel eposta tekrar | ✅ |
| Kullanicilar | durum değer listesi (personel: Aktif, İzinli, Ayrıldı) | CHECK | 23514 | personel durum gecersiz | ✅ |
| Kullanicilar | kullanici_id <> ust_personel_id | CHECK | 23514 | personel kendi ustu | ✅ |
| Kullanicilar | rol_id | NOT NULL | 23502 | personel rol bos | ✅ |
| Kullanicilar | rol_id | FK | 23503 | personel: olmayan rol | ✅ |
| Kullanicilar | sube_id | FK | 23503 | personel: olmayan sube | ✅ |
| Kullanicilar | ust_personel_id | FK | 23503 | personel: olmayan ust | ✅ |
| Roller | Kullanicilar kullanıyorsa silinemez | RESTRICT | 23503 | kullanilan rol silinemez | ✅ |
| Subeler | Kullanicilar (personel) kullanıyorsa silinemez | RESTRICT | 23503 | personeli olan sube silinemez | ✅ |
| Kutuphane_Kartlari | barkod_no | UNIQUE | 23505 | kart barkod tekrar | ✅ |
| Kutuphane_Kartlari | üye başına tek aktif kart | KISMİ UNIQUE | 23505 | ikinci aktif kart | ✅ |
| Kutuphane_Kartlari | durum değer listesi | CHECK | 23514 | kart durum gecersiz | ✅ |
| Kutuphane_Kartlari | gecerlilik_bitis >= verilme_tarihi | CHECK | 23514 | kart bitis < verilme | ✅ |
| Kutuphane_Kartlari | barkod_no | NOT NULL | 23502 | kart barkod bos | ✅ |
| Kutuphane_Kartlari | uye_id (Kullanicilar) | FK | 23503 | kart: olmayan uye | ✅ |
| Bildirimler | tur değer listesi | CHECK | 23514 | bildirim tur gecersiz | ✅ |
| Bildirimler | kanal değer listesi | CHECK | 23514 | bildirim kanal gecersiz | ✅ |
| Bildirimler | mesaj | NOT NULL | 23502 | bildirim mesaj bos | ✅ |
| Bildirimler | uye_id (Kullanicilar) | FK | 23503 | bildirim: olmayan uye | ✅ |
| Denetim_Loglari | islem_turu değer listesi | CHECK | 23514 | log islem_turu gecersiz | ✅ |
| Denetim_Loglari | personel_id (Kullanicilar) | FK | 23503 | log: olmayan personel | ✅ |
| Kullanicilar | Logu varsa silinemez (personel) | RESTRICT | 23503 | logu olan personel silinemez | ✅ |
| Denetim_Loglari | güncelleme yasağı (tetikleyici) | TRIGGER | P0001 | log guncellenemez | ✅ |
| Denetim_Loglari | silme yasağı (tetikleyici) | TRIGGER | P0001 | log silinemez | ✅ |

Anahtar (PRIMARY KEY) tekrarı ayrıca test edilmedi; kimlik sütunları otomatik üretilir.

## Modül 1 ek: kullanıcı, rol ve yetki yapısı (BAG-30)

Testler `tests/modul1/BAG-30_kullanici_rol_yetki_test.sql` içindedir (**K**); denetim ve kart kuralları önceki testlerdedir.

| Tablo | Kısıt | Tür | Beklenen hata | Test | Durum |
|---|---|---|---|---|---|
| Yetkiler | yetki_adi | UNIQUE, NOT NULL | 23505, 23502 | K: yetki adi tekrar / bos | ✅ |
| Rol_Yetkileri | (rol_id, yetki_id) | PRIMARY KEY | 23505 | K: ayni rol-yetki cifti ikinci kez | ✅ |
| Rol_Yetkileri | rol_id, yetki_id | FK | 23503 | K: olmayan rol / olmayan yetki | ✅ |
| Rol_Yetkileri | rol_id, yetki_id | NOT NULL | 23502 | K: rol bos / yetki bos | ✅ |
| Roller | Kullanıcısı olan rol silinemez | FK (RESTRICT) | 23503 | K: kullanicisi olan rol silinemez | ✅ |
| Kullanicilar | rol_id | FK | 23503 | K: kullanici olmayan rol | ✅ |
| Kullanicilar | üye ve personelde e-posta ve şifre özeti zorunlu | CHECK | 23514 | K: uye e-posta bos / sifre ozeti bos | ✅ |
| Kullanicilar | üyede uyelik_tipi_id zorunlu | CHECK | 23514 | K: uye icin uyelik tipi bos | ✅ |
| Kullanicilar | personelde sube_id zorunlu | CHECK | 23514 | K: personel icin sube bos | ✅ |
| Kullanicilar | durum listesi türe göre (personel: Aktif, İzinli, Ayrıldı; diğerleri: Aktif, Askıda, Kapalı) | CHECK | 23514 | K: uye Izinli / personel Askida | ✅ |
| Kullanicilar | olum_yili >= dogum_yili (yazar) | CHECK | 23514 | K: yazar olum yili dogum yilindan once | ✅ |
| Kullanicilar | personel kendi üstü olamaz | CHECK | 23514 | K: personel kendi ustu olamaz | ✅ |
| Kutuphane_Kartlari, Bildirimler, Odunc_Islemleri, Kitap_Rezervasyonlari, Masa_Rezervasyonlari, Etkinlik_Katilimcilari, Okuma_Istatistikleri | uye_id yalnızca Üye rolündeki kullanıcıya bağlanır | TETİKLEYİCİ (fn_rol_kontrol) | 23514 | K: kart personele, bildirim yazara, ödünç alan personel, masa rezervasyonu personel | ✅ |
| Denetim_Loglari, Odunc_Islemleri, Odunc_Uzatmalar, Hasar_Kayitlari, Ceza_Odemeleri, Etkinlikler | personel sütunları yalnızca personel rollerine (1, 2, 3) bağlanır | TETİKLEYİCİ (fn_rol_kontrol) | 23514 | K: denetim kaydı üye adına, veren personel üye, etkinliği üye oluşturamaz | ✅ |
| Kitap_Yazar | yazar_id yalnızca Yazar rolündeki kullanıcıya bağlanır | TETİKLEYİCİ (fn_rol_kontrol) | 23514 | K: kitabin yazari uye olamaz | ✅ |

**Eksik testler (Kullanıcı–Rol–Yetki geçişiyle gelen kısıtlar):** `Yetkiler` ve `Rol_Yetkileri` tablolarının kısıtları ile `Kullanicilar` tablosundaki `ck_kullanici_personel_alani` (personel için şube zorunlu) ve `ck_kullanici_uye_alani` (üye için üyelik tipi zorunlu) kuralları için negatif test henüz yazılmamıştır; yukarıdaki ✅ işaretleri yalnızca mevcut testleri kapsar.

# Kısıt test matrisi: Modül 2

Testler `tests/modul2/negatif_modul2.sql` içindedir. Yazar kayıtları `Yazarlar` görünümü üzerinden eklenir; kısıtlar `Kullanicilar` tablosundadır (Yazar rolü).

| Tablo | Kısıt | Tür | Beklenen hata | Test | Durum |
|---|---|---|---|---|---|
| Yayinevleri | yayinevi_adi | UNIQUE, NOT NULL | 23505, 23502 | yayinevi adi tekrar / bos | ✅ |
| Kategoriler | (ust_kategori_id, kategori_adi), kök adı | UNIQUE | 23505 | alt / kok kategori adi tekrar | ✅ |
| Kategoriler | kendi üstü olamaz | CHECK | 23514 | kategori kendi ustu | ✅ |
| Kategoriler | kategori_adi | NOT NULL | 23502 | kategori adi bos | ✅ |
| Kategoriler | ust_kategori_id | FK, RESTRICT | 23503 | olmayan ust kategori / alt kategorili silinemez | ✅ |
| Kullanicilar (Yazarlar görünümü) | olum_yili >= dogum_yili | CHECK | 23514 | olum yili < dogum yili | ✅ |
| Kullanicilar (Yazarlar görünümü) | ad, soyad | NOT NULL | 23502 | yazar adi / soyadi bos | ✅ |
| Kitaplar | isbn | UNIQUE | 23505 | isbn tekrar | ✅ |
| Kitaplar | basim_yili, sayfa_sayisi, baski_no | CHECK | 23514 | basim yili / sayfa / baski testleri | ✅ |
| Kitaplar | kitap_adi, yayinevi_id, kategori_id | NOT NULL | 23502 | kitap ... bos | ✅ |
| Kitaplar | yayinevi_id, kategori_id | FK, RESTRICT | 23503 | olmayan / kitapli silinemez | ✅ |
| Kitap_Yazar | (kitap_id, yazar_id) | PK, NOT NULL | 23505, 23502 | kitap-yazar tekrar / bos | ✅ |
| Kitap_Yazar | yazar_sirasi, katki_turu | CHECK | 23514 | yazar sirasi 0 / katki turu gecersiz | ✅ |
| Kitap_Yazar | kitap_id, yazar_id (Kullanicilar) | FK, RESTRICT | 23503 | olmayan kitap-yazar / kitapli yazar silinemez | ✅ |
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

Tüm testler `tests/modul3/negatif_modul3.sql` içindedir. Hepsi hatalı veriyi gönderir ve beklenen hata koduyla reddedilmesini bekler. `uye_id` ve `personel_id` sütunları artık `Kullanicilar` tablosunu gösterir.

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

# Kısıt test matrisi: Modül 4

Testler üç dosyadadır: `tests/modul4/negatif_modul4.sql` (tablo kısıtları, **N**), `tests/modul4/BAG-53_test.sql` (iş kuralı ve yordam hataları, **T01-T17**) ve `tests/modul4/BAG-13_test.sql` (DDL testleri, **B13**). Hepsi hatalı veriyi gönderir ve beklenen hata koduyla reddedilmesini bekler. Tetikleyici ve yordam kurallarında hata kodu `P0001` (RAISE EXCEPTION) olur.

| Tablo | Kısıt | Tür | Beklenen hata | Test | Durum |
|---|---|---|---|---|---|
| Calisma_Salonlari | (sube_id, salon_adi) (uq_salon_sube) | UNIQUE | 23505 | N: salon adi tekrar | ✅ |
| Calisma_Salonlari | kapasite > 0 | CHECK | 23514 | T07: sıfır kapasiteli salon | ✅ |
| Calisma_Salonlari | durum değer listesi | CHECK | 23514 | N: salon durum gecersiz | ✅ |
| Calisma_Salonlari | sessiz ve grup salonu birlikte olamaz | CHECK | 23514 | N: salon hem sessiz hem grup | ✅ |
| Calisma_Salonlari | salon_adi, kapasite | NOT NULL | 23502 | N: salon adi / kapasite bos | ✅ |
| Calisma_Salonlari | sube_id | FK | 23503 | N: salon olmayan sube | ✅ |
| Calisma_Salonlari | Masası olan salon silinemez | FK (NO ACTION) | 23503 | N: masali salon silinemez | ✅ |
| Calisma_Salonlari | kapasite, mevcut etkinlik kontenjanından küçük olamaz | TETİKLEYİCİ | P0001 | T12: etkinlik kontenjanından düşük salon kapasitesi | ✅ |
| Masalar | koltuk_sayisi > 0 | CHECK | 23514 | N: masa koltuk sayisi 0 | ✅ |
| Masalar | durum değer listesi | CHECK | 23514 | N: masa durum gecersiz | ✅ |
| Masalar | (salon_id, masa_numarasi) | UNIQUE | 23505 | N: masa numarasi tekrar | ✅ |
| Masalar | masa_numarasi | NOT NULL | 23502 | N: masa numarasi bos | ✅ |
| Masalar | salon_id | FK | 23503 | N: masa olmayan salon | ✅ |
| Masa_Rezervasyonlari | bitis_saati > baslangic_saati | CHECK | 23514 | N: bitis = baslangic; T01: sıfır süreli rezervasyon (yordam) | ✅ |
| Masa_Rezervasyonlari | durum değer listesi | CHECK | 23514 | N: rezervasyon durum gecersiz | ✅ |
| Masa_Rezervasyonlari | Giriş Yapıldı ise giris_zamani dolu | CHECK | 23514 | N: giris yapildi ama giris zamani bos | ✅ |
| Masa_Rezervasyonlari | aynı masada çakışan rezervasyon (ex_masa_rezervasyon_cakismaz) | EXCLUDE | 23P01 | B13: ayni masada cakisma; N: masa cakisma | ✅ |
| Masa_Rezervasyonlari | aynı üyenin çakışan rezervasyonu (ex_uye_rezervasyon_cakismaz) | EXCLUDE | 23P01 | T06: aynı üyenin çakışan ikinci rezervasyonu | ✅ |
| Masa_Rezervasyonlari | baslangic_saati | NOT NULL | 23502 | N: rezervasyon baslangic bos | ✅ |
| Masa_Rezervasyonlari | uye_id, masa_id | FK (RESTRICT) | 23503 | N: rezervasyon olmayan uye / masa | ✅ |
| Masa_Rezervasyonlari | Rezervasyonu olan masa / üye silinemez | FK (RESTRICT) | 23503 | N: rezervasyonlu masa silinemez / rezervasyonlu uye silinemez | ✅ |
| Masa_Rezervasyonlari | üye aktif, üyelik geçerli, masa aktif | YORDAM | P0001 | T02-T05: olmayan / askıdaki / süresi dolmuş üye, arızalı masa | ✅ |
| Etkinlikler | bitis_zamani > baslangic_zamani | CHECK | 23514 | T08: sıfır süreli etkinlik | ✅ |
| Etkinlikler | kontenjan > 0 | CHECK | 23514 | N: etkinlik kontenjan 0 | ✅ |
| Etkinlikler | durum değer listesi | CHECK | 23514 | N: etkinlik durum gecersiz | ✅ |
| Etkinlikler | baslik | NOT NULL | 23502 | N: etkinlik baslik bos | ✅ |
| Etkinlikler | (salon_id, sube_id) salonla eşleşmeli | BİLEŞİK FK | 23503 | T09: başka şubeye bağlı salonla etkinlik | ✅ |
| Etkinlikler | sube_id, olusturan_personel_id | FK | 23503 | N: etkinlik olmayan sube / personel | ✅ |
| Etkinlikler | aynı salonda çakışan planlı etkinlik (ex_salon_etkinlik_cakismaz) | EXCLUDE | 23P01 | T11: aynı salonda çakışan etkinlik | ✅ |
| Etkinlikler | kontenjan salon kapasitesini aşamaz | TETİKLEYİCİ | P0001 | B13: salon kapasitesini aşan etkinlik; T10 | ✅ |
| Etkinlik_Katilimcilari | (etkinlik_id, uye_id) | PRIMARY KEY | 23505 | N: ayni uye ayni etkinlige iki kez | ✅ |
| Etkinlik_Katilimcilari | durum değer listesi | CHECK | 23514 | N: katilim durum gecersiz | ✅ |
| Etkinlik_Katilimcilari | uye_id | FK | 23503 | N: katilim olmayan uye | ✅ |
| Etkinlik_Katilimcilari | olmayan etkinliğe kayıt | TETİKLEYİCİ | P0001 | N: katilim olmayan etkinlik | ✅ |
| Etkinlik_Katilimcilari | kontenjan dolunca kayıt reddedilir | TETİKLEYİCİ | P0001 | B13: kontenjanı aşan kayıt | ✅ |
| Etkinlik_Katilimcilari | iptal edilmiş etkinliğe / askıdaki üyeyle kayıt | YORDAM | P0001 | T13, T14 | ✅ |
| Okuma_Istatistikleri | ay 1-12 aralığında | CHECK | 23514 | B13; N: ay = 0 / ay = 13; T16 (yordam) | ✅ |
| Okuma_Istatistikleri | yil > 0 | CHECK | 23514 | N: yil = 0 | ✅ |
| Okuma_Istatistikleri | alinan_kitap_sayisi >= 0 | CHECK | 23514 | T15: negatif kitap sayısı | ✅ |
| Okuma_Istatistikleri | zamaninda_iade, geciken_iade, masa_kullanim, etkinlik_katilim >= 0 | CHECK | 23514 | N: dört sayaç için negatif değer | ✅ |
| Okuma_Istatistikleri | (uye_id, yil, ay) | UNIQUE | 23505 | N: ayni uye ayni ay ikinci istatistik | ✅ |
| Okuma_Istatistikleri | uye_id | NOT NULL, FK | 23502, 23503 | N: istatistik uye bos / olmayan uye | ✅ |
| Okuma_Istatistikleri | Ödülü olan istatistik silinemez | FK (RESTRICT) | 23503 | N: odullu istatistik silinemez | ✅ |
| Ayin_Odulleri | odul_turu değer listesi | CHECK | 23514 | B13; T17: geçersiz ödül türü | ✅ |
| Ayin_Odulleri | (istatistik_id, odul_turu) | UNIQUE | 23505 | N: ayni odul ikinci kez | ✅ |
| Ayin_Odulleri | istatistik_id | FK | 23503 | N: odul olmayan istatistik | ✅ |
| Ayin_Odulleri | verilme_tarihi | NOT NULL | 23502 | N: odul tarihi bos | ✅ |

Testsiz kısıt kalmadı. Anahtar (PRIMARY KEY) tekrarı yalnızca bileşik anahtarlı `Etkinlik_Katilimcilari` için ayrıca test edildi; diğer tablolarda kimlik sütunları otomatik üretilir (GENERATED ALWAYS). `(salon_id, sube_id)` benzersizliği (`uq_salon_id_sube`) bileşik yabancı anahtarın hedefidir ve T09 ile dolaylı sınanır.
