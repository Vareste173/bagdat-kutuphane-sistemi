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
