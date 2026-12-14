# BAG-24: Sunum ve Demo Akışı

## Sunum amacı

BAĞDAT; üyelik, kitap kataloğu, ödünç-iade, çalışma alanı ve etkinlik süreçlerini tek bir PostgreSQL veritabanında birleştiren kütüphane yönetim sistemidir. Sunum, bir üyenin kütüphanedeki temel yolculuğunu gösterir: üyeliği doğrulanır, kitap bulunur ve dolaşım işlemleri yapılır; ardından üye çalışma masası ayırıp etkinliğe kaydolur.

## Sunum sırası ve konuşmacı akışı

Yaklaşık süre: **7-9 dakika**. Ekip, modül sorumlularına göre bölümleri paylaşabilir.

| Süre | Bölüm | Gösterilecek içerik |
|---|---|---|
| 0:00-0:45 | Açılış | Kütüphanedeki kitap, ödünç, masa ve etkinlik bilgilerinin tek sistemde izlenmesi ihtiyacı. |
| 0:45-1:30 | Veri modeli | `docs/er.png` üzerinden dört modül ve temel ilişkiler: üye, kitap nüshası, ödünç, çalışma alanı ve etkinlik. |
| 1:30-2:15 | Üyelik | Üye ve üyelik tipinin kitap hakkı, ödünç süresi ve masa rezervasyon sınırlarını belirttiğini göster. |
| 2:15-3:15 | Katalog | Kitap arama görünümünden kitabı, yazarını, kategorisini ve şubedeki rafta nüsha sayısını göster. |
| 3:15-4:30 | Dolaşım | Ödünç kaydı, son teslim tarihi, iade ve ceza ilişkisinin nasıl tutulduğunu göster. |
| 4:30-6:15 | Alan ve etkinlik | Aktif üyeye masa rezervasyonu oluştur; etkinlik açıp üyeyi kaydet; sonuçları sorgula. |
| 6:15-7:00 | Kapanış | Kısıtlar, saklı yordamlar ve raporlamanın sağladığı veri bütünlüğünü özetle. |

## Demo öncesi hazırlık

1. PostgreSQL test veritabanına Modül 1-4 tablolarını, logic dosyalarını ve örnek verileri sırayla yükleyin.
2. Modül 2'deki `v_kitap_arama` görünümünün oluşturulduğunu doğrulayın.
3. Modül 3 ve 4 yordamlarının yüklü olduğunu doğrulayın.
4. Demo işlemlerini canlı veya ayrı bir test veritabanında yapın; örnek verileri kullanan görev zamanlayıcılarını demo/test sırasında kapalı tutun.
5. Sorguları önceden bir SQL editöründe açın. Sunum yapan kişinin bilgisayarında PostgreSQL yoksa veritabanını ekip arkadaşlarından biri çalıştırsın ve ekranını paylaşsın.

## Demo adımları

### 1. Üyelik bilgisini göster

**Söylenecek:** “Önce üyenin durumunu ve üyelik tipinin belirlediği kullanım sınırlarını görüyoruz.”

```sql
SELECT u.uye_id, u.ad, u.soyad, u.durum,
       t.tip_adi, t.max_kitap_hakki, t.max_odunc_gun,
       t.max_rezervasyon_saat
FROM Uyeler u
JOIN Uyelik_Tipleri t ON t.uyelik_tipi_id = u.uyelik_tipi_id
WHERE u.durum = 'Aktif'
ORDER BY u.uye_id
LIMIT 5;
```

**Beklenen:** Aktif üyeler ve üyelik tiplerinin kuralları listelenir. Bir sonraki adımlarda örnek verideki aktif üye `uye_id = 1` kullanılacaktır.

### 2. Katalogda kitap ara

**Söylenecek:** “Kitap adı, yazar, kategori ve şube bazındaki rafta bulunan nüsha sayısı arama görünümünde bir araya geliyor.”

```sql
SELECT kitap_id, kitap_adi, yazarlar, kategori_adi,
       sube_adi, mevcut_kopya_sayisi
FROM v_kitap_arama
WHERE mevcut_kopya_sayisi > 0
ORDER BY kitap_adi
LIMIT 5;
```

**Beklenen:** Rafta en az bir nüshası olan örnek kitaplar görünür.

### 3. Dolaşım kayıtlarını göster

**Söylenecek:** “Kitabın başlık kaydı ile fiziksel nüshası ayrıdır. Ödünç ve iade işlemleri belirli nüshaya bağlanır; gecikme veya hasar varsa ceza ilişkili kayıtta izlenir.”

```sql
SELECT o.odunc_id, u.uye_id, u.ad, u.soyad,
       k.kitap_adi, kk.kopya_id,
       o.odunc_tarihi, o.son_teslim_tarihi,
       o.teslim_edildigi_tarih, o.durum,
       c.ceza_turu, c.toplam_tutar, c.odeme_durumu
FROM Odunc_Islemleri o
JOIN Uyeler u ON u.uye_id = o.uye_id
JOIN Kitap_Kopyalari kk ON kk.kopya_id = o.kopya_id
JOIN Kitaplar k ON k.kitap_id = kk.kitap_id
LEFT JOIN Cezalar c ON c.odunc_id = o.odunc_id
ORDER BY o.odunc_tarihi DESC, o.odunc_id
LIMIT 8;
```

**Beklenen:** Örnek ödünç kayıtları; varsa ceza bilgileriyle beraber görünür. Bu adım salt-okuma sorgusudur.

### 4. Çalışma masası rezervasyonu oluştur

**Söylenecek:** “Üye aktif olmalı, masa aktif olmalı ve rezervasyon süresi üyelik tipinin izin verdiği sınırı aşmamalı. Zaman çakışmaları veritabanı kısıtlarıyla engelleniyor.”

Örnek seed ile `uye_id = 1` ve `masa_id = 1` kullanın. Saat çakışmasını önlemek için gelecekteki bir aralık seçilmiştir.

```sql
BEGIN;

SELECT sp_masa_rezervasyon_olustur(
    1,
    1,
    date_trunc('hour', NOW() + INTERVAL '3 days'),
    date_trunc('hour', NOW() + INTERVAL '3 days') + INTERVAL '1 hour'
) AS rezervasyon_id;
```

Rezervasyonu doğrulayın:

```sql
SELECT rezervasyon_id, uye_id, masa_id,
       baslangic_saati, bitis_saati, durum
FROM Masa_Rezervasyonlari
WHERE uye_id = 1
  AND masa_id = 1
ORDER BY rezervasyon_id DESC
LIMIT 1;
```

**Beklenen:** Yeni rezervasyon `Aktif` durumuyla görünür.

### 5. Etkinlik oluştur ve üyeyi kaydet

**Söylenecek:** “Personel etkinliği oluşturuyor; sistem salonun şubesini, kapasiteyi ve zaman çakışmasını denetliyor. Üye yalnızca planlanan etkinliğe ve kontenjan dolmamışsa kaydolabiliyor.”

Örnek seed ile şube 1, salon 2, personel 1 ve üye 1 kullanılır. Etkinlik kontenjanı salon kapasitesini aşmayacak şekilde 20 seçilmiştir.

```sql
INSERT INTO Etkinlikler (
    sube_id, salon_id, olusturan_personel_id,
    baslik, aciklama, baslangic_zamani, bitis_zamani,
    kontenjan, durum
)
VALUES (
    1, 2, 1,
    'BAG-24 demo etkinliği',
    'Sunum sırasında oluşturulan örnek etkinlik',
    NOW() + INTERVAL '20 days',
    NOW() + INTERVAL '20 days 1 hour',
    20,
    'Planlandı'
)
RETURNING etkinlik_id;
```

`RETURNING` sonucundaki kimliği aşağıdaki `<ETKINLIK_ID>` yerine yazarak üye kaydını oluşturun:

```sql
SELECT sp_etkinlik_kayit_ol(<ETKINLIK_ID>, 1);
```

Katılım kaydını doğrulayın:

```sql
SELECT e.etkinlik_id, e.baslik, e.durum AS etkinlik_durumu,
       k.uye_id, k.durum AS kayit_durumu, k.katildi_mi
FROM Etkinlikler e
JOIN Etkinlik_Katilimcilari k ON k.etkinlik_id = e.etkinlik_id
WHERE e.baslik = 'BAG-24 demo etkinliği'
  AND k.uye_id = 1;
```

**Beklenen:** Etkinlik `Planlandı`, kayıt `Kayıtlı`, yoklama `FALSE` görünür.

### 6. Demo verisini geri al

Masa rezervasyonu adımındaki `BEGIN` ile başlayan işlemi aynı SQL oturumunda bitirin:

```sql
ROLLBACK;
```

**Not:** `ROLLBACK`, bu demoda eklenen etkinlik, katılım ve masa rezervasyonunu geri alır. Komutlar farklı oturumlarda çalıştırıldıysa işlem kapsamı korunmayabilir; bu durumda demo için ayrı bir veritabanı kullanın.

## Sunum kapanış cümlesi

> “BAĞDAT; üyelik kurallarını, kitap dolaşımını ve çalışma alanı/etkinlik rezervasyonlarını ilişkisel veri modeli, kısıtlar ve saklı yordamlarla birlikte yönetiyor. Böylece hem günlük işlemler hem de raporlamaya temel olan kayıtlar tutarlı kalıyor.”

## Gösterim öncesi hızlı kontrol listesi

- [ ] Örnek veriler ve gerekli Modül 1-4 SQL dosyaları yüklenmiş.
- [ ] `v_kitap_arama` ve kullandığımız yordamlar çalışıyor.
- [ ] Üye 1, masa 1, şube 1, salon 2 ve personel 1 test veritabanında mevcut.
- [ ] Etkinlik zamanı, mevcut etkinlikle çakışmıyor.
- [ ] Her SQL adımı aynı veritabanında çalıştırılıyor.
- [ ] PostgreSQL başka bir ekip üyesindeyse ekran paylaşımı ve yedek demo veritabanı hazır.
