# Performans ölçümü (BAG-27)

Amaç: indekslerin gerçekten fark yarattığını ölçmek. Ölçüm, ana veritabanı yerine ayrı bir veritabanında (`bagdat_perf`)
`generate_series` ile üretilen geçici büyük veri üzerinde yapılır. Bu veri depoya konmaz, yalnızca üreten betik (`sql/96_perf.sql`) girer.
Dosya ortaktır: her modül sahibi kendi bölümünü ekler.

## Yöntem
1. `bagdat_perf` veritabanı `sql/install.sql` ile kurulur.
2. `sql/96_perf.sql` çalıştırılır: önce indekssiz `EXPLAIN (ANALYZE, BUFFERS)`, sonra indeks eklenip aynı sorgular ölçülür.
3. Her ölçüm bir ısınma turundan sonra 5 kez çalıştırılır; tabloya **medyan** ve **en iyi** süre yazılır (ms).
4. Plan türü (Seq Scan, Bitmap Index Scan, Index Scan) çıktıdaki plan düğümlerinden alınır.

**Ortam:** PostgreSQL sürümü: 17.10 | İşlemci/RAM: Intel Core i7-13620H, 32 GB | İşletim sistemi: Windows 64 bit | Tarih: 14.12.2026

## Modül 1: bildirim ve denetim kaydı sorguları (200.000 bildirim, 200.000 denetim kaydı)

> Bu bölüm `docs/performans.md` dosyasının sonuna AYNEN eklenecek (Modül 2 ve Modül 3 bölümlerinden sonra).
> Üretici betik: `sql/01_modul1/07_perf.sql` (son birleştirmede `sql/96_perf.sql` sonuna eklenir).

**Ortam (bu bölümün ölçümü):** PostgreSQL sürümü: 16.15 | Ortam: Linux (bulut sandbox) | Tarih: 16.12.2026
**Not:** Süreler makineye göre değişir. Medine kendi bilgisayarında (Docker) ölçüp aşağıdaki sayıları kendi değerleriyle değiştirebilir; plan türleri (Seq Scan → indeks taraması) aynı kalmalıdır.

İndeksler:
- `ix_bildirim_okunmamis` = `(uye_id) WHERE okundu_mu = false` (kısmi indeks, yalnızca okunmamış bildirimleri kapsar).
- `ix_log_tablo_kayit` = `(tablo_adi, kayit_id)` (denetim kaydı arama indeksi).

`Uyeler.eposta` zaten `UNIQUE` kısıtıyla indekslendiği için ölçüme alınmadı.

| Sorgu | Durum | Plan düğümleri | Medyan süre (ms) | En iyi süre (ms) |
|---|---|---|---|---|
| Bir üyenin okunmamış bildirimleri | İndekssiz | Gather, Seq Scan | 20,108 | 16,098 |
| Bir üyenin okunmamış bildirimleri | Kısmi indeksli | Bitmap Heap Scan, Bitmap Index Scan | 0,006 | 0,005 |
| Bir kaydın denetim geçmişi | İndekssiz | Gather, Seq Scan | 16,094 | 14,524 |
| Bir kaydın denetim geçmişi | İndeksli | Index Scan | 0,005 | 0,005 |

Tablo boyutu (bildirimler): 48 MB | Kısmi indeks: 48 kB | Denetim tablosu: 16 MB | Denetim indeksi: 3216 kB

**Yorum:** İndekssiz durumda PostgreSQL iki tabloyu da baştan sona taradı (Seq Scan) ve her biri onlarca milisaniye sürdü. İndeksle aynı sorgular yaklaşık 3000 kat hızlandı. Kısmi indeksin avantajı boyutudur: bildirimlerin yalnızca yaklaşık yüzde 2'si okunmamış olduğu için indeks tablonun yüzde 1'inden küçüktür (48 kB, tablo 48 MB) ve okunmuş yüz binlerce bildirim indekse hiç girmez. Denetim indeksi tabloya göre daha büyüktür (3216 kB, tablo 16 MB); bedeli, her yeni denetim kaydında indeksin de güncellenmesidir. Denetim kayıtları güncellenemez ve silinemez, bu yüzden indeks yalnızca eklemede güncellenir.

## Modül 2: kitap adı arama (`ILIKE '%...%'`, 100.000 kitap)

İndeks: `ix_kitap_adi_trgm` = `GIN (kitap_adi gin_trgm_ops)` (pg_trgm). Mevcut B-tree indeksi (`ix_kitap_adi_lower`) baştan eşleşmeyen aramaya yardım etmediği için bu ölçümde belirleyici değildir.

| Sorgu | Durum | Plan düğümleri | Medyan süre (ms) | En iyi süre (ms) | Eşleşen satır |
|---|---|---|---|---|---|
| `ILIKE '%zerd%'` (nadir) | İndekssiz | Seq Scan | 341,518 | 336,989 | 1 |
| `ILIKE '%zerd%'` (nadir) | GIN indeksli | Bitmap Index Scan + Bitmap Heap Scan | 0,020 | 0,014 | 1 |
| `ILIKE '%deniz%'` (yaygın) | İndekssiz | Seq Scan | 350,316 | 333,068 | 5000 |
| `ILIKE '%deniz%'` (yaygın) | GIN indeksli | Bitmap Index Scan + Bitmap Heap Scan | 21,446 | 21,345 | 5000 |

Tablo boyutu: 19 MB | İndeks boyutu: 4896 kB

**Yorum:** İndekssiz durumda iki sorgu da tablonun tamamını taradı (Seq Scan) ve yaklaşık 340-350 ms sürdü. GIN indeksiyle nadir arama binlerce kat, yaygın arama ise yaklaşık 16 kat hızlandı. Yaygın aramada da indeks kullanıldı, ancak 5000 satırın tablodan okunması gerektiği için kazanç daha küçük kaldı. Bunun bedeli, tablo boyutunun yaklaşık dörtte biri kadar ek disk alanı ve ekleme/güncelleme sırasında indeksin de güncellenmesidir.

## Modül 3: geciken ödünçler (`teslim_edildigi_tarih IS NULL AND son_teslim_tarihi < CURRENT_DATE`, 100.000 ödünç kaydı)

İndeks: `ix_odunc_acik_gecikme` = `(son_teslim_tarihi) WHERE teslim_edildigi_tarih IS NULL` (kısmi indeks, yalnızca açık kayıtları kapsar). Mevcut `ux_kopya_tek_acik_odunc` indeksi bu sorguya yardım edebileceği için ölçümün indekssiz kısmında geçici kaldırıldı, ölçümden sonra yeniden kuruldu.

Veri: 100.009 ödünç kaydı, bunların 155'i açık (iade edilmemiş), 93'ü gecikmiş.

| Sorgu | Durum | Plan düğümleri | Medyan süre (ms) | En iyi süre (ms) | Okunan blok | Eşleşen satır |
|---|---|---|---|---|---|---|
| Geciken açık ödünçler | İndekssiz | Seq Scan | 14,664 | 14,565 | 1031 | 93 |
| Geciken açık ödünçler | Kısmi indeksli | Bitmap Index Scan + Bitmap Heap Scan | 0,044 | 0,044 | 3 | 93 |

Tablo boyutu: 8248 kB | İndeks boyutu: 16 kB

**Yorum:** İndekssiz durumda PostgreSQL 100 bin satırın tamamını tarayıp (Seq Scan) yaklaşık 99.900 satırı eledi ve sorgu yaklaşık 14,7 ms sürdü. Kısmi indeksle aynı sorgu yaklaşık 0,044 ms'ye düştü, yani yaklaşık 330 kat hızlandı; okunan blok sayısı da 1031'den 3'e indi. Kazancın nedeni, indeksin yalnızca açık kayıtları (155 satır) içermesidir: indeks tablonun yüzde 1'inden azını kapsadığı için yalnızca 16 kB tutar ve iade edilmiş yüzlerce bin kayıt indekse hiç girmez. Bedeli çok küçüktür; yalnızca açık kayıt eklenirken/güncellenirken indeks de güncellenir. Planlayıcı Index Scan yerine Bitmap Index Scan seçti; eşleşen satırlar az olduğu için her iki yöntemin sonucu aynıdır.

<!-- Diğer modüller kendi bölümlerini buraya "## Modül X: ..." başlığıyla ekler. -->

## Modül 4: masa rezervasyonu sorguları (`masa_id` + tarih aralığı, 100.000 rezervasyon)

> Bu bölüm `docs/performans.md` dosyasının sonuna eklenir (Modül 3 bölümünden sonra). Üretici betik: `sql/96_perf.sql` içindeki "Modül 4 performans ölçümü" bölümü.
> Sayılar `sql/96_perf.sql` çıktısından (indekssiz/indeksli özet tablolar) kopyalanır; aşağıdaki `____` alanları doldurulmadan teslim edilmez.

Sorular: bir masanın belirli bir gündeki rezervasyonları nasıl bulunuyor, ve mevcut `EXCLUDE` (GiST) indeksleri bu sorguya yardım ediyor mu?

- **A (tarih aralığı):** `WHERE masa_id = ? AND baslangic_saati >= ? AND baslangic_saati < ?`
- **B (çakışma):** `WHERE masa_id = ? AND durum IN ('Aktif', 'Giriş Yapıldı') AND tsrange(baslangic_saati, bitis_saati) && tsrange(?, ?)` (EXCLUDE kısıtının ifadesiyle aynı)

Yeni indeks: `ix_masa_rez_masa_baslangic` = B-tree `(masa_id, baslangic_saati)`.

| Sorgu | Durum | Plan düğümleri | Medyan süre (ms) | En iyi süre (ms) |
|---|---|---|---|---|
| A: tarih aralığı | Yalnızca mevcut indeksler | ____ | ____ | ____ |
| A: tarih aralığı | Yeni B-tree indeksli | ____ | ____ | ____ |
| B: çakışma (tsrange) | Yalnızca mevcut indeksler | ____ | ____ | ____ |
| B: çakışma (tsrange) | Yeni B-tree indeksli | ____ | ____ | ____ |

Tablo boyutu: ____ | Yeni B-tree boyutu: ____ | EXCLUDE GiST indeks boyutu: ____ | Günlük eşleşen satır: ____

**Yorum** (sonuçlara bakarak 3-4 cümleyle yazın): A sorgusunda plan ne oldu, mevcut EXCLUDE indeksi A'ya yardım etti mi (kısmi indeks `durum` süzgeci olmayan sorguya uygulanamaz, B sorgusu ise ifade ve süzgeç aynı olduğu için kullanabilir)? Yeni B-tree indeksi A'yı kaç kat hızlandırdı, B'ye etkisi ne oldu? İndeksin boyutu ve ekleme maliyeti nedir?
