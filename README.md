# 📚 BAĞDAT - Akıllı Kütüphane ve Materyal Yönetim Sistemi

**Veritabanı Ve Yönetim Sistemleri (VTYS) Dönem Projesi**

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-database-336791?logo=postgresql&logoColor=white)
![Tablolar](https://img.shields.io/badge/tablo-28-blue)
![Modüller](https://img.shields.io/badge/mod%C3%BCl-4-green)
![Proje Yönetimi](https://img.shields.io/badge/Jira-proje%20y%C3%B6netimi-0052CC?logo=jira&logoColor=white)

BAĞDAT; üniversite ve şehir kütüphanelerinin kitap, yazar, yayınevi, nüsha ve üye yönetimini tek bir ilişkisel veritabanında toplayan bir kütüphane otomasyon sistemidir. Sistem; veri bütünlüğünü sağlamak ve anlık durum takibi yapmak amacıyla tetikleyiciler (triggers), saklı yordamlar (stored procedures), görünümler (views) ve kısıtlar (constraints) kullanılarak PostgreSQL üzerinde tasarlanmıştır.

## 📑 İçindekiler

- [Çözülen problem](#-çözülen-problem)
- [Temel özellikler](#-temel-özellikler)
- [Proje grubu ve iş bölümü](#-proje-grubu-ve-iş-bölümü)
- [Veri modeli](#-veri-modeli)
- [Teknik tasarım kararları](#-teknik-tasarım-kararları)
- [Kurulum ve çalıştırma](#-kurulum-ve-çalıştırma)
- [Test süreci](#-test-süreci)
- [Klasör yapısı](#-klasör-yapısı)
- [Çalışma düzeni](#-çalışma-düzeni)
- [Proje durumu](#-proje-durumu)
- [Dokümanlar ve veri kaynakları](#-dokümanlar-ve-veri-kaynakları)

## 🎯 Çözülen problem

Geleneksel kütüphane sistemlerinde kitap takibi düzensizdir, iade ve ceza süreçleri elle yürütülür, masa ve salon doluluğu anlık görülemez. BAĞDAT bu sorunları şöyle çözer:

| Sorun | BAĞDAT'ın çözümü |
|---|---|
| Sistemde "mevcut" görünen kitap rafta bulunamaz, teslim süresi geçse de ceza takibi yapılmaz | Her fiziksel nüsha ayrı tutulur; iade ve gecikme cezası saklı yordamlarla otomatik işlenir |
| Öğrenci gelmeden salon ve masa doluluğunu göremez | Masa ve salon rezervasyonları veritabanında tutulur; saat çakışmaları kısıtlarla engellenir |
| Kitap hasar görürse veya kaybolursa sorumluluk ve tazminat belirsizdir | Hasar kaydı ödünç kaydına bağlanır; ceza ve ödemeler ayrı kaydedilir |

## ✨ Temel özellikler

- 📖 Kitap başlığı (`Kitaplar`) ile rafta duran fiziksel nüsha (`Kitap_Kopyalari`) ayrı yönetilir
- 🔄 Ödünç verme, iade ve süre uzatma işlemleri **saklı yordamlarla tek işlem (transaction)** olarak yürütülür
- 💸 Gecikme ve hasar cezaları ödünç kaydına bağlanır; **ödenmemiş cezası olan üye yeni ödünç alamaz**
- 🔖 Kitap rezervasyonları; süresi dolunca zamanlanmış görevle kapatılır
- 🪑 Çalışma masası rezervasyonlarında **saat çakışması veritabanı kısıtıyla engellenir**
- 🎟️ Etkinlik kaydı ve kontenjan yönetimi
- 🏆 Okuma istatistiklerine dayalı aylık ödül arşivi
- ⚙️ Üyelik kuralları (kitap hakkı, süre, uzatma sayısı, günlük ceza) kodun içinde değil `Uyelik_Tipleri` tablosunda tutulur; program değiştirmeden güncellenebilir
- 🕵️ Personelin kritik değişiklikleri `Denetim_Loglari` tablosuna kaydedilir

**Hedef kullanıcılar:** üyeler (öğrenci, akademisyen), kütüphane personeli ve yönetici.

## 👥 Proje grubu ve iş bölümü

| Ekip üyesi | Sorumlu modül |
|---|---|
| Medine Gül Enser | Modül 1: Üyelik, personel ve sistem |
| Hayrunnisa Sarı | Modül 2: Katalog ve envanter |
| Saliha Esma Sönmezsoy | Modül 3: Dolaşım |
| İrem Çelik | Modül 4: Çalışma alanları ve okuma teşviki |

Ortak işler (depo düzeni, kurulum, şema birleştirme, rapor, sunum) ve grup görevleri (modüller arası görünümler, performans, negatif testler, demo) ekip olarak yürütülür. Görev takibi Jira üzerinden yapılır.


<img width="1478" height="800" alt="image" src="https://github.com/user-attachments/assets/add4ff98-52af-4934-b3e4-aea1404d21af" />
<img width="1093" height="481" alt="image" src="https://github.com/user-attachments/assets/7057559e-fabc-479c-b46a-43aa5df6d73f" />
<img width="1167" height="458" alt="image" src="https://github.com/user-attachments/assets/23b633a6-74cd-4fe4-bafd-b61b0bf001cb" />
<img width="1120" height="438" alt="image" src="https://github.com/user-attachments/assets/c189537a-8202-487e-aaaa-6afcdfe74e61" />
<img width="1107" height="305" alt="image" src="https://github.com/user-attachments/assets/f96f32f5-a88f-4e99-b1fd-13e6a1c1fc43" />
<img width="1596" height="772" alt="image" src="https://github.com/user-attachments/assets/bb13bb2e-bdf2-4111-9b84-61023cdb2cf6" />



## 🗂️ Veri modeli

Model **4 modülde toplam 28 tablodan** oluşur. Merkezde `Kullanicilar` ve `Kitap_Kopyalari` vardır; kullanıcılar (üye, personel, yönetici ve yazar) tek tabloda rol bilgisiyle tutulur. `Uyeler`, `Personel` ve `Yazarlar` eski sorgularla uyumluluk için rol filtreli görünümlerdir. Altı çoka çok ilişki ara varlıklarla çözülür.

| Modül | Tablolar |
|---|---|
| **1. Kullanıcı, rol, yetki ve sistem** (9) | `Kullanicilar`, `Roller`, `Yetkiler`, `Rol_Yetkileri`, `Uyelik_Tipleri`, `Subeler`, `Kutuphane_Kartlari`, `Bildirimler`, `Denetim_Loglari` |
| **2. Katalog ve envanter** (6) | `Yayinevleri`, `Kategoriler`, `Kitaplar`, `Kitap_Yazar`, `Raflar`, `Kitap_Kopyalari` |
| **3. Dolaşım** (6) | `Odunc_Islemleri`, `Odunc_Uzatmalar`, `Kitap_Rezervasyonlari`, `Cezalar`, `Ceza_Odemeleri`, `Hasar_Kayitlari` |
| **4. Çalışma alanları ve okuma teşviki** (7) | `Calisma_Salonlari`, `Masalar`, `Masa_Rezervasyonlari`, `Etkinlikler`, `Etkinlik_Katilimcilari`, `Okuma_Istatistikleri`, `Ayin_Odulleri` |

### ER diyagramı

![ER Diyagramı](docs/er.png)

ER diyagramı [dbdiagram.io](https://dbdiagram.io) ile hazırlanmıştır. DBML kaynağı `docs/er.dbml` dosyasındadır. DBML; CHECK kısıtlarını, kısmi benzersiz indeksleri ve EXCLUDE kısıtlarını ifade edemediği için bunlar yalnızca not olarak yer alır, gerçek tanımları `sql/` klasöründeki dosyalardadır.

## 🧠 Teknik tasarım kararları

- **Nüsha ayrımı:** Kitabın başlık bilgisi ile fiziksel nüsha ayrı tutulur; böylece her nüshanın durumu, rafı ve şubesi ayrı ayrı bilinir.
- **Bileşik yabancı anahtarlar:** `Raflar`–`Kitap_Kopyalari`, `Hasar_Kayitlari`–`Odunc_Islemleri`, `Cezalar`–`Hasar_Kayitlari`, `Kitap_Rezervasyonlari`–`Kitap_Kopyalari` ve `Etkinlikler`–`Calisma_Salonlari` ilişkilerinde kullanılır. Birbirine bağlı iki bilgi (örneğin kopyanın şubesi ile rafın şubesi) tetikleyiciye gerek kalmadan tutarlı kalır.
- **Kısmi benzersiz indeksler:** Bir nüshanın aynı anda yalnızca bir açık ödünç kaydı olabilir; üye başına aynı anda yalnızca bir aktif kütüphane kartı bulunabilir.
- **Çakışma kısıtı:** Masa rezervasyonlarında saat çakışmaları veritabanı kısıtlarıyla önlenir.
- **Saklı yordamlar:** Ödünç verme, iade, süre uzatma ve masa rezervasyonu tek işlem olarak yürütülür.
- **Kuralların veride tutulması:** Üyelik kuralları `Uyelik_Tipleri` tablosundadır; kodda sabit değer yoktur.
- **Bilinçli türetilmiş tablo:** `Okuma_Istatistikleri`, performans için tutulan bir özet tablodur ve ay sonunda yordamla doldurulur.
- **Denetim:** Personelin kritik değişiklikleri `Denetim_Loglari` tablosuna kaydedilir.

## 🚀 Kurulum ve çalıştırma

**Gereksinimler:** PostgreSQL 16+ ve `psql` komut satırı aracı. Veritabanını ve kurulum komutlarını çalıştırabilen bir PostgreSQL hesabı gerekir.

`psql` ve `createdb`, aksi belirtilmedikçe geçerli işletim sistemi kullanıcısının adını PostgreSQL rolü olarak kullanır. PostgreSQL hesabınız farklıysa komutlara `-U <postgres-login-rolü>` ekleyin.

```bash
# 1. Depoyu klonlayın
git clone <depo-adresi>
cd <depo-klasoru>

# 2. Veritabanını oluşturun
createdb bagdat

# 3. Tüm şemayı, mantığı ve örnek veriyi kurun
psql -d bagdat -v ON_ERROR_STOP=1 -f sql/install.sql
```

Gerekli PostgreSQL eklentileri (`btree_gist`, `pgcrypto` vb.) `sql/00_setup.sql` içinde açılır. Windows kullanıyorsanız komutları Git Bash veya WSL içinde çalıştırın.

## ✅ Test süreci

Testler ek kütüphane gerektirmeden `psql` ile çalışır. Her test dosyası bir işlem içinde çalışır ve sonunda `ROLLBACK` yapar, yani veritabanını kirletmez. Hem olumlu hem de **reddedilmesi gereken** durumlar test edilir.

```bash
# Temiz veritabanı kur ve tüm testleri çalıştır
bash tests/run_all.sh
```

Test dosyası adı kuralı: `tests/modulX/BAG-N_test.sql`.

## 📁 Klasör yapısı

```
bagdat/
├── README.md
├── CONTRIBUTING.md
├── docs/            # rapor, ER diyagramı, sunum, demo senaryosu
├── sql/
│   ├── 00_setup.sql
│   ├── install.sql              # tüm modülleri doğru sırayla kurar
│   ├── 01_modul1/               # kullanıcı, rol, yetki ve sistem
│   ├── 02_modul2/               # katalog ve envanter
│   ├── 03_modul3/               # dolaşım
│   ├── 04_modul4/               # çalışma alanları ve okuma teşviki
│   └── 96_… 99_                 # performans, çapraz sorgular, görünümler, roller
├── data/            # örnek veri dosyaları (CSV) ve kaynak notları
├── tools/           # veri üretim betikleri
└── tests/           # run_all.sh ve modül testleri
```

## 🤝 Çalışma düzeni

Her görev için aynı akış izlenir:

1. Jira'da görev "Devam Ediyor" yapılır; her görevin tek bir atanan kişisi vardır.
2. `main` güncellenir ve görev için dal açılır: `feature/BAG-11-odunc-yordamlari`
3. Küçük ve sık commit atılır. Mesaj biçimi: `BAG-11: sp_iade_al gecikme cezası eklendi`
4. Görevin test dosyası yazılır ve `bash tests/run_all.sh` yerelde geçer.
5. Pull request açılır; ekipten başka biri inceler, dalı çekip testleri çalıştırır.
6. En az 1 onay ve geçen testlerden sonra `main`'e birleştirilir; Jira'da görev "Bitti" olur.

`main` dalına doğrudan push yapılmaz.

## 📈 Proje durumu

| Modül | Tablolar | Örnek veri | İş mantığı | Testler |
|---|---|---|---|---|
| 1. Kullanıcı, rol, yetki ve sistem | ✅ | ✅ | ✅ | ✅ |
| 2. Katalog ve envanter | ✅ | ✅ | ✅ | ✅ |
| 3. Dolaşım | ✅ | ✅ | ✅ | ✅ |
| 4. Çalışma alanları, okuma teşviki | ✅ | ✅ | ✅ | ✅ |

✅ tamamlandı · 🟨 devam ediyor · ⬜ başlanmadı

## 🖥️ Demo: Docker + Adminer Ekran Görüntüleri

`docker compose up -d` ile ayağa kaldırılan PostgreSQL 16 üzerinde Adminer (`http://localhost:8080`) kullanılarak gösterilmiştir. Aşağıdaki her görüntü, altındaki sorgunun gerçek çıktısıdır.
### 1) Üyelik kuralları kodda değil veride

<img width="1895" height="905" alt="image" src="https://github.com/user-attachments/assets/8b7eea85-f4d8-4500-aaa6-293b737eca80" />

```sql
SELECT tip_adi, max_kitap_hakki, max_odunc_gun, max_uzatma_sayisi, gunluk_ceza_tutari
FROM Uyelik_Tipleri ORDER BY uyelik_tipi_id;
```

**Sorgunun amacı:** Kitap hakkı, ödünç süresi, uzatma sayısı ve günlük ceza gibi kuralların programın içinde değil `Uyelik_Tipleri` tablosunda tutulduğunu göstermek. Kural değişirse kod değil tek satır güncellenir.

**Çıktı neden doğru:** Tabloda `02_seed.sql` ile eklenen üç tip var ve değerler seed dosyasıyla birebir aynı: Öğrenci (3 kitap, 15 gün, 3 uzatma, günlük 1,50), Akademisyen (10 kitap, 30 gün, 5 uzatma, günlük 1,00), Misafir (2 kitap, 7 gün, uzatma yok, günlük 2,00). Tablodaki `CHECK` kısıtları sıfır veya negatif değer girilmesini engeller.

---

### 2) Üye başına tek aktif kütüphane kartı

<img width="1888" height="822" alt="image" src="https://github.com/user-attachments/assets/e6c98049-4cff-4ef6-83ca-766ecaaf7ef2" />


```sql
SELECT uye_id, barkod_no, durum FROM Kutuphane_Kartlari WHERE uye_id = 1;
```

**Sorgunun amacı:** Bir üyenin kayıp kartı geçmişte saklanırken aynı anda yalnızca bir `Aktif` kartı olabileceğini göstermek. Bu kural, `WHERE durum = 'Aktif'` koşullu **kısmi benzersiz indeksle** (`ux_kart_tek_aktif`) sağlanır.

**Çıktı neden doğru:** Üye 1'in iki kartı var: `KART-1001` (Aktif) ve `ESKI-1001` (Kayıp). Seed verisi ilk 5 üyeye eski bir kayıp kart ekler. Aynı üyeye ikinci bir aktif kart eklenmeye çalışılırsa `duplicate key value violates unique constraint "ux_kart_tek_aktif"` hatasıyla reddedilir; kayıp kart ise indeksin kapsamı dışında olduğu için sorun çıkarmaz.

---

### 3) Denetim tetikleyicisi (trigger)

<img width="1915" height="823" alt="image" src="https://github.com/user-attachments/assets/6669b819-6f7f-431d-a0f6-2d256c38dfc4" />


```sql
SET bagdat.personel_id = '1';
UPDATE Uyelik_Tipleri SET gunluk_ceza_tutari = 2.50 WHERE tip_adi = 'Öğrenci';
SELECT log_id, personel_id, tablo_adi, islem_turu, eski_deger, yeni_deger
FROM Denetim_Loglari ORDER BY log_id DESC LIMIT 1;
```

**Sorgunun amacı:** `Uyelik_Tipleri` ve `Personel` tablolarındaki her ekleme, güncelleme ve silmenin `trg_uyelik_tipi_denetim` ve `trg_personel_denetim` tetikleyicileri tarafından `Denetim_Loglari` tablosuna otomatik yazıldığını göstermek. İşlemi yapan personel, oturum değişkeninden (`SET bagdat.personel_id`) okunur.

**Çıktı neden doğru:** `UPDATE` 1 satırı etkiledi. Hiçbir `INSERT` komutu yazmadığımız halde `Denetim_Loglari` tablosuna şu kayıt düştü: `personel_id = 1` (oturumda tanıttığımız personel), `tablo_adi = uyelik_tipleri`, `islem_turu = UPDATE`. `eski_deger` alanı satırın değişmeden önceki halini JSON olarak tutar (günlük ceza 1.50). Yeni değer `yeni_deger` alanındadır. `log_id` 10 çünkü seed sırasında eklenen 3 üyelik tipi ve 6 personel zaten 9 `INSERT` logu üretmişti. Personel tablosunda `sifre_hash` alanı loga yazılmaz (`to_jsonb(OLD) - 'sifre_hash'`).

---

### 4) Loglar değiştirilemez ve silinemez

<img width="1918" height="787" alt="image" src="https://github.com/user-attachments/assets/d1ddbc73-be91-46b3-88f1-bf15dfaff0d6" />


```sql
UPDATE Denetim_Loglari SET islem_turu = 'INSERT' WHERE log_id = 1;
```

**Sorgunun amacı:** Denetim kaydının sonradan değiştirilerek izin silinemeyeceğini göstermek. `trg_log_koru` tetikleyicisi, `Denetim_Loglari` üzerindeki her `UPDATE` ve `DELETE` işleminden önce çalışıp hata fırlatır.

**Çıktı neden doğru:** Beklenen sonuç bir hatadır, ve hata alındı: `Denetim kayıtları değiştirilemez veya silinemez` (`fn_log_koru()` fonksiyonundaki `RAISE EXCEPTION`). Yani sorgunun hata vermesi, korumanın çalıştığının kanıtıdır. Not: `TRUNCATE` satır tetikleyicilerini çalıştırmadığı için ek olarak `99_roles.sql` içinde `yonetici_rol` için `UPDATE, DELETE, TRUNCATE` yetkileri bu tablodan kaldırılmıştır.

---

### 5) Personel hiyerarşisi (recursive CTE)

<img width="1898" height="837" alt="image" src="https://github.com/user-attachments/assets/ee06be8a-e394-4c56-a3e0-f7a99ef98cef" />


```sql
WITH RECURSIVE hiyerarsi AS (
    SELECT personel_id, ad || ' ' || soyad AS ad_soyad, 1 AS seviye, (ad || ' ' || soyad)::text AS yol
    FROM Personel WHERE ust_personel_id IS NULL
    UNION ALL
    SELECT p.personel_id, p.ad || ' ' || p.soyad, h.seviye + 1, h.yol || ' > ' || p.ad || ' ' || p.soyad
    FROM Personel p JOIN hiyerarsi h ON p.ust_personel_id = h.personel_id
)
SELECT seviye, ad_soyad, yol FROM hiyerarsi ORDER BY yol;
```

**Sorgunun amacı:** `Personel` tablosu kendine bağlıdır (`ust_personel_id`). Recursive CTE, üstü olmayan yöneticiden başlayıp her adımda altındakileri ekleyerek tüm yönetim ağacını tek sorguda çıkarır.

**Çıktı neden doğru:** 6 satır döndü ve seed verisindeki 6 personelin tamamı ağaçta yer aldı. Seviye 1: Selin Aksoy (yönetici, üstü yok). Seviye 2: Burak Aydın, Derya Şahin ve Murat Koç (doğrudan yöneticiye bağlı). Seviye 3: Okan Çetin (Derya Şahin'e bağlı) ve Gizem Öztürk (Murat Koç'a bağlı). `yol` sütunu bu zinciri açıkça gösterir. Seed dosyasındaki `ust_personel_id` değerleriyle birebir uyumludur.

---

### 6) Üye özet görünümü (`v_uye_ozet`)

<img width="1527" height="521" alt="image" src="https://github.com/user-attachments/assets/77c5e26e-42c8-451d-b0d2-913e44bf42d1" />


```sql
SELECT * FROM v_uye_ozet ORDER BY uye_id LIMIT 5;
```

**Sorgunun amacı:** Personelin bir üyeyi sorgularken dört tabloya (`Uyeler`, `Uyelik_Tipleri`, `Kutuphane_Kartlari`, dolaşım ve ceza tabloları) ayrı ayrı bakmasını gerektirmeyen tek satırlık özet sunmak. Görünüm, satırları çoğaltıp toplamları bozmaması için `JOIN` yerine alt sorgular kullanır.

**Çıktı neden doğru:** Her üye için tek satır döndü. Üyelik tipleri seed formülüyle uyumludur (üye 1 Misafir, 2 Öğrenci, 3 Akademisyen, 4 Misafir, 5 Öğrenci). `aktif_kart_barkod` her üye için tek ve aktif karttır (`KART-1001` ... `KART-1005`); üye 1-5'in kayıp kartları bu sütuna girmez. Üye 4 ve 5'in birer açık ödüncü, üye 3'ün ise 15,00 ödenmemiş cezası vardır; bu değerler Modül 3'ün dolaşım ve ceza verisinden gelir.


## 📎 Dokümanlar ve veri kaynakları

- 📄 Proje uygulama planı: `docs/BAGDAT_Proje_Plani.pdf`
- 🗺️ ER diyagramı: `docs/er.png`, `docs/er.pdf`, `docs/er.dbml`
- 📊 Proje raporu: `docs/Bağdat_proje_dosyası_VTYS.pdf`

**Örnek veri kaynakları:** Kullanılan veri setlerinin adı, bağlantısı, lisansı ve dönüştürme adımları `data/README.md` dosyasında belirtilir. Üye ve personel verileri gerçek kişilere ait değildir; üretilmiştir.

## 🛠️ Teknolojiler

- **Veritabanı:** PostgreSQL (tablolar, kısıtlar, indeksler, saklı yordamlar, tetikleyiciler, görünümler, transaction)
- **Sürüm kontrolü:** Git ve GitHub
- **Proje yönetimi:** Jira
- **Modelleme:** dbdiagram.io
