# BAGDAT-56 — Alan ve Etkinlik Demo Adımları

## Görevin amacı

Bu bölüm, BAĞDAT kütüphane sisteminde bir üyenin çalışma masası ayırmasını ve bir etkinliğe kaydolmasını gösterir. Bu dosya yalnızca **BAGDAT-56** kapsamındadır; tüm sunum akışı için BAG-24 dosyasına bakılır.

## Demo öncesi

- Modül 1 tabloları ve örnek verileri yüklenmiş olmalı.
- Modül 4 için sırasıyla `sql/04_modul4/01_ddl.sql`, `02_seed.sql` ve `03_logic.sql` çalıştırılmış olmalı.
- Demo komutlarını aynı PostgreSQL bağlantısında çalıştırın. İşlemler sonunda `ROLLBACK` ederek örnek değişiklikleri geri alın.
- Aşağıdaki örneklerde seed verisindeki `uye_id = 1`, `masa_id = 1`, `sube_id = 1`, `salon_id = 2` ve `personel_id = 1` kullanılır.

## 1. Çalışma masası ayırma

**Sunumda söyle:** “Üye aktif ve üyeliği geçerliyse, aktif bir masa için üyelik tipinin izin verdiği süre kadar rezervasyon yapabilir. Aynı masa veya üye için çakışan zaman aralıkları veritabanında engellenir.”

Örnek üye ve masanın mevcut durumunu kontrol edin:

```sql
SELECT u.uye_id, u.durum AS uye_durumu,
       m.masa_id, m.durum AS masa_durumu,
       ut.max_rezervasyon_saat
FROM Uyeler u
JOIN Uyelik_Tipleri ut ON ut.uyelik_tipi_id = u.uyelik_tipi_id
CROSS JOIN Masalar m
WHERE u.uye_id = 1
  AND m.masa_id = 1;
```

Bir saatlik rezervasyon oluşturup sonucunu görüntüleyin:

```sql
BEGIN;

SELECT sp_masa_rezervasyon_olustur(
    1,
    1,
    date_trunc('hour', NOW() + INTERVAL '3 days'),
    date_trunc('hour', NOW() + INTERVAL '3 days') + INTERVAL '1 hour'
) AS rezervasyon_id;
```

```sql
SELECT rezervasyon_id, uye_id, masa_id,
       baslangic_saati, bitis_saati, durum
FROM Masa_Rezervasyonlari
WHERE uye_id = 1
  AND masa_id = 1
ORDER BY rezervasyon_id DESC
LIMIT 1;
```

**Beklenen sonuç:** Yeni rezervasyon listelenir ve durumu `Aktif` olur.

## 2. Etkinlik oluşturup üyeyi kaydetme

**Sunumda söyle:** “Etkinlik oluşturulurken salonun şubeyle eşleşmesi, salon kapasitesi ve aynı salondaki zaman çakışmaları denetlenir. Kayıt yordamı da etkinliğin planlanmış olmasını, üyenin aktifliğini ve kontenjanı kontrol eder.”

Örnek veride şube 1'deki salon 2'nin kapasitesi 25'tir. 20 kişilik etkinliği mevcut seed etkinliklerinden farklı bir tarihe ekleyin:

```sql
INSERT INTO Etkinlikler (
    sube_id, salon_id, olusturan_personel_id,
    baslik, aciklama, baslangic_zamani, bitis_zamani,
    kontenjan, durum
)
VALUES (
    1, 2, 1,
    'BAGDAT-56 demo etkinliği',
    'Alan ve etkinlik akışının gösterimi',
    NOW() + INTERVAL '20 days',
    NOW() + INTERVAL '20 days 1 hour',
    20,
    'Planlandı'
)
RETURNING etkinlik_id;
```

`RETURNING` sonucundaki `etkinlik_id` değerini kullanarak üyeyi kaydedin:

```sql
SELECT sp_etkinlik_kayit_ol(<ETKINLIK_ID>, 1);
```

`<ETKINLIK_ID>` yerine gerçek sayısal kimliği yazın. Ardından sonucu kontrol edin:

```sql
SELECT e.etkinlik_id, e.baslik,
       e.durum AS etkinlik_durumu,
       k.uye_id, k.durum AS kayit_durumu, k.katildi_mi
FROM Etkinlikler e
JOIN Etkinlik_Katilimcilari k ON k.etkinlik_id = e.etkinlik_id
WHERE e.baslik = 'BAGDAT-56 demo etkinliği'
  AND k.uye_id = 1;
```

**Beklenen sonuç:** Etkinlik durumu `Planlandı`, üye kayıt durumu `Kayıtlı`, yoklama değeri `FALSE` görünür.

## 3. Demo kayıtlarını geri alma

Aynı veritabanı bağlantısında:

```sql
ROLLBACK;
```

Bu, demo sırasında oluşturulan masa rezervasyonunu, etkinliği ve katılım kaydını geri alır. SQL komutları farklı bağlantılarda çalıştırılırsa işlem geri alınmayabilir.

## Kısa sunum özeti

> “Modül 4, çalışma alanı rezervasyonlarında üyelik süresini ve zaman çakışmalarını; etkinliklerde ise salon kapasitesini, planlama durumunu ve katılımcı kontenjanını kontrol ediyor. Böylece alan ve etkinlik işlemleri tutarlı biçimde yönetiliyor.”
