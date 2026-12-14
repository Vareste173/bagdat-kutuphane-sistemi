# BAGDAT-56: Modül 4 Alan ve Etkinlik Demo Adımları

Bu demo, çalışma masası rezervasyonu oluşturmayı ve bir üyeyi etkinliğe kaydetmeyi gösterir.
Tahmini sunum süresi 2-3 dakikadır. SQL komutları mevcut Modül 4 yordamlarını kullanır; yeni bir özellik geliştirmez.

## Ön koşullar

- Modül 1 tabloları ve örnek verileri yüklenmiş olmalı.
- Modül 4 DDL, seed ve logic dosyaları yüklenmiş olmalı.
- Örnek veritabanında üye 1, masa 1, şube 1, salon 2 ve personel 1 bulunmalı.
- Komutları aynı veritabanı oturumunda çalıştırın. Deneme kayıtları en sonda `ROLLBACK` ile geri alınır.

## Sunuma giriş

Şunu söyle:

> “Şimdi Modül 4'te üyenin çalışma masası ayırmasını ve bir etkinliğe kaydolmasını göstereceğim. Sistem rezervasyon süresini, masa uygunluğunu ve etkinlik kontenjanını kontrol ediyor.”

## 1. Masa rezervasyonu oluştur

Şunu söyle:

> “Önce üye için uygun bir masaya bir saatlik rezervasyon oluşturuyorum.”

Sonra çalıştır:

```sql
BEGIN;

SELECT sp_masa_rezervasyon_olustur(
    1,
    1,
    date_trunc('hour', NOW() + INTERVAL '3 days'),
    date_trunc('hour', NOW() + INTERVAL '3 days') + INTERVAL '1 hour'
) AS rezervasyon_id;
```

Rezervasyonun oluştuğunu doğrula:

```sql
SELECT rezervasyon_id, uye_id, masa_id,
       baslangic_saati, bitis_saati, durum
FROM Masa_Rezervasyonlari
WHERE uye_id = 1
  AND masa_id = 1
ORDER BY rezervasyon_id DESC
LIMIT 1;
```

Beklenen sonuç: rezervasyon görünür ve durumu `Aktif` olur.

Şunu vurgula:

> “Rezervasyon kaydedildi. Aynı masa veya aynı üye için çakışan aktif rezervasyon veritabanı tarafından engelleniyor.”

## 2. Etkinlik oluştur ve üyeyi kaydet

Şunu söyle:

> “Şimdi personelin bir etkinlik oluşturmasını ve üyenin bu etkinliğe kaydolmasını gösteriyorum.”

Şube 1'de, salon 2'de kontenjanı 20 olan bir etkinlik oluştur. `RETURNING` sonucundaki etkinlik kimliğini not et:

```sql
INSERT INTO Etkinlikler (
    sube_id, salon_id, olusturan_personel_id,
    baslik, aciklama, baslangic_zamani, bitis_zamani,
    kontenjan, durum
)
VALUES (
    1, 2, 1,
    'Modül 4 tanıtım etkinliği',
    'Alan ve etkinlik akışının gösterimi',
    NOW() + INTERVAL '20 days',
    NOW() + INTERVAL '20 days 1 hour',
    20,
    'Planlandı'
)
RETURNING etkinlik_id;
```

`<ETKINLIK_ID>` yazan yere bir önceki sorgunun döndürdüğü sayıyı koyup komutu çalıştır:

```sql
SELECT sp_etkinlik_kayit_ol(<ETKINLIK_ID>, 1);
```

Katılımcı kaydını doğrula:

```sql
SELECT e.baslik, e.durum AS etkinlik_durumu,
       k.uye_id, k.durum AS kayit_durumu, k.katildi_mi
FROM Etkinlikler e
JOIN Etkinlik_Katilimcilari k ON k.etkinlik_id = e.etkinlik_id
WHERE e.baslik = 'Modül 4 tanıtım etkinliği'
  AND k.uye_id = 1;
```

Beklenen sonuç: etkinlik `Planlandı`, kayıt `Kayıtlı`, yoklama `FALSE` görünür.

Şunu söyle:

> “Üyenin kaydı kontenjan içinde oluşturuldu. Etkinlik tamamlandığında yoklama bilgisi de saklanabilir.”

## Sunumu bitir

> “Böylece Modül 4'te hem çalışma alanı rezervasyonu hem de etkinlik kaydı akışını gördük. Şimdi bu bölüm birleşik demo senaryosuna aktarılabilir.”

## Temizleme

Demo sırasında `BEGIN` çalıştırdıysan, eklenen deneme kayıtlarını geri almak için aynı veritabanı oturumunda çalıştır:

```sql
ROLLBACK;
```
