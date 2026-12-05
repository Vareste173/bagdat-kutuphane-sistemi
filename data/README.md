# Örnek veri notları (BAG-30)

## Veri stratejisi (hibrit)
| Veri | Yöntem | Dosya / betik |
|---|---|---|
| Çekirdek veri (şube, üyelik tipi, rol, salon, masa) | Elle yazılır | sql/01_modul1/02_seed.sql, sql/04_modul4/02_seed.sql |
| Kitap, yazar, yayınevi, kategori, kopya | Elle derlenmiş liste + betikle SQL üretimi | tools/uret_katalog.py, data/kitaplar.csv |
| Üye ve personel | Faker (tr_TR), sabit tohum 42 | tools/uret_veri.py, data/uyeler.csv, data/personel.csv |
| Ödünç, rezervasyon, masa, etkinlik | SQL (generate_series, setseed) | modül seed dosyaları |
| Performans verisi | Yalnızca sql/96_perf.sql ile geçici üretilir, depoya girmez | - |

## Kaynak ve lisans
- **data/kitaplar.csv**: 100 kitap, 45 yazar. Başlıklar, yazarlar ve basım yılları bilinen gerçek eserlere dayanır
  ve ekip tarafından elle derlenmiştir; hiçbir dış veri setinden dosya kopyalanmamıştır.
  **ISBN, sayfa sayısı ve yayınevi eşleştirmesi örnek amaçlı üretilmiştir, gerçek değildir** (rapora bu şekilde yazın).
  Kitap bilgileri ve yıllar kaynakça için kontrol edilebilir; kesin bilgi gerekirse ilgili kitabın künyesine bakın.
- Plan Goodbooks-10k (zygmuntz/goodbooks-10k) alt kümesi öneriyordu. Bu sürümde kullanılmadı; kullanılırsa lisansı
  deponun sayfasından doğrulayıp buraya ve rapor kaynakçasına ekleyin.
- **uyeler.csv / personel.csv**: Faker ile üretilmiştir, gerçek kişi içermez; e-postalar `ornek.bagdat.test` alanındadır;
  sifre_hash alanı sahte hash dizesidir (düz şifre yok).

## Ortak hacim ve tarih kuralları (modüller uyumlu olsun)
| Konu | Kural |
|---|---|
| Şube | 3 (BAG-2'de elle) |
| Üye / personel | 60 / 8 |
| Kitap / yazar / kopya | 100 / 45 / 214 (son 3 kitabın kopyası yok) |
| Raf | Her şubede 8 |
| Ödünç hareketi | en az 60 (BAG-10) |
| Veri tarih aralığı | 2026-01-01 ile 2026-11-30 arası (öneri; ekip onaylasın) |
| Kopya durumu | Modül 2'de 'Rafta'; BAG-10 açık ödünçteki kopyaları 'Ödünçte' yapar |
| Tekrar üretilebilirlik | Sabit tohum (Faker 42, setseed 0.42) |

## Yeniden üretme
```
python3 tools/uret_katalog.py     # sql/02_modul2/02_seed.sql ve data/kitaplar.csv
pip install faker && python3 tools/uret_veri.py   # data/uyeler.csv ve data/personel.csv
```
