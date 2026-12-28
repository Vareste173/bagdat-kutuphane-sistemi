---
title: "BAĞDAT: Akıllı Kütüphane ve Materyal Yönetim Sistemi"
subtitle: "Veritabanı ve Yönetim Sistemleri (VTYS) Dönem Projesi Raporu"
---

# 1. Proje ve grup bilgileri

**Proje adı:** BAĞDAT - Akıllı Kütüphane ve Materyal Yönetim Sistemi

**Proje alanı:** Kütüphane Yönetimi ve Otomasyon Sistemleri

| Sıra | Ad soyad | Okul numarası | Sorumlu modül |
|---|---|---|---|
| 1 | Medine Gül Enser | 02240224173 | Modül 1: Kullanıcı, rol, yetki ve sistem |
| 2 | Hayrunnisa Sarı | 02230224045 | Modül 2: Katalog ve envanter |
| 3 | Saliha Esma Sönmezsoy | 02240224145 | Modül 3: Dolaşım |
| 4 | İrem Çelik | 02240224160 | Modül 4: Çalışma alanları ve okuma teşviki |

Kaynak kodu GitHub'da (`Vareste173/bagdat-kutuphane-sistemi`) tutulmuş, görevler Jira ile takip edilmiştir. Her görev ayrı bir dalda geliştirilmiş, başka bir ekip üyesinin incelemesi ve geçen testlerle `main` dalına birleştirilmiştir.

# 2. Projenin tanımı

## 2.1 Kısa proje özeti

BAĞDAT, üniversite ve şehir kütüphanelerinin kitap, yazar, yayınevi, nüsha ve üye yönetimini tek bir ilişkisel veritabanında toplayan bir kütüphane otomasyon sistemidir. Hedef kullanıcıları üyeler (öğrenci, akademisyen), kütüphane personeli ve yöneticidir. Sistem ödünç, iade ve süre uzatma işlemlerini, kitap rezervasyonlarını, gecikme ve hasar cezalarını, çalışma masası rezervasyonlarını, etkinlik kayıtlarını ve okuma istatistiklerine dayalı aylık ödül arşivini yönetir.

## 2.2 Çözülmek istenen problem

Geleneksel kütüphane sistemlerinde kitap takibi düzensizdir, iade ve ceza süreçleri elle yürütülür, masa ve salon doluluğu anlık görülemez. Bu durum hem aradığı kaynağa ya da çalışma alanına ulaşamayan öğrencileri ve akademisyenleri hem de iş yükü ile veri hatası artan personeli etkiler.

- **Sorun 1:** Sistemde "mevcut" görünen bir kitap rafta bulunamaz. Teslim süresi geçse de iade ve ceza takibi otomatik yapılmadığı için kayıt güncellenmez.
- **Sorun 2:** Öğrenci kütüphaneye geldiğinde salonların doluluğunu önceden göremez ve yer bulamayabilir.
- **Sorun 3:** Ödünç alınan kitabın hasar görmesi ya da kaybolması durumunda kimin sorumlu olduğu ve ne kadar tazminat alınacağı kayıt altına alınmadığı için tartışma konusu olur.

## 2.3 Önerilen çözüm

BAĞDAT, kütüphanenin fiziksel ve operasyonel süreçlerini PostgreSQL üzerinde kurulan ilişkisel bir veritabanıyla otomatikleştirir. Kitabın başlık bilgisi (Kitaplar) ile rafta duran fiziksel nüsha (Kitap_Kopyalari) ayrı tutulur; böylece her nüshanın durumu, rafı ve şubesi ayrı ayrı bilinir. Veri bütünlüğü anahtarlar, kısıtlar, bileşik yabancı anahtarlar ve tetikleyicilerle sağlanır; ödünç verme, iade, süre uzatma ve masa rezervasyonu gibi işlemler saklı yordamlarla tek işlem olarak yürütülür. Üyelik kuralları (kitap hakkı, süre, uzatma sayısı, günlük ceza) kodun içinde değil Uyelik_Tipleri tablosunda tutulur, böylece program değiştirmeden güncellenebilir. Ayrıca ödenmemiş cezası olan üyenin yeni ödünç alması engellenir, süresi dolan kitap rezervasyonları zamanlanmış görevle (yordamla) kapatılır ve masa rezervasyonlarında saat çakışmaları veritabanı kısıtlarıyla önlenir. Personelin kritik değişiklikleri Denetim_Loglari tablosuna kaydedilir.

| Sorun | BAĞDAT'ın çözümü |
|---|---|
| "Mevcut" görünen kitap rafta bulunamaz, süresi geçen ödünç takip edilmez | Her fiziksel nüsha ayrı tutulur; iade ve gecikme cezası saklı yordamlarla otomatik işlenir |
| Öğrenci gelmeden salon ve masa doluluğunu göremez | Masa ve salon rezervasyonları veritabanında tutulur; doluluk görünümle okunur, saat çakışmaları kısıtlarla engellenir |
| Hasar veya kayıpta sorumluluk ve tazminat belirsizdir | Hasar kaydı ödünç kaydına bağlanır; ceza ve ödemeler ayrı kaydedilir |

# 3. ER diyagramı

Aşağıdaki diyagram sistemin üst düzey varlıklarını ve ilişkilerini gösterir. Yeşil kutular, çoka çok (N:M) ilişkiyi çözen ara varlıklardır.

![Üst düzey ER diyagramı](rapor_gorselleri/er_ust_duzey.png){width=85%}

Diyagram sistemi dört modülde toplar: kullanıcı, rol, yetki ve sistem tabloları, katalog ve envanter, dolaşım, çalışma alanları ve okuma teşviki. Üyeler, personel, yöneticiler ve katalogdaki yazarlar tek bir Kullanicilar tablosunda tutulur; her kullanıcının bir rolü (Roller) vardır, rolün yapabileceği işlemler ise Yetkiler tablosundaki dört yetki (Create, Read, Update, Delete) ile Rol_Yetkileri ara tablosu üzerinden tanımlanır. Üye rolündeki kullanıcılar ödünç alma, kitap rezervasyonu, masa rezervasyonu ve etkinlik kaydı yapar; personel bu işlemleri yürütür, yönetici ise rolleri, yetkileri ve üyelik kurallarını belirler. Bu dört işlem de ayrı bir ara varlıkla (Odunc_Islemleri, Kitap_Rezervasyonlari, Masa_Rezervasyonlari, Etkinlik_Katilimcilari) kaydedilir; kitap ile yazar arasındaki çoka çok ilişki de Kitap_Yazar ile çözülür. Gecikme ve hasar cezaları ödünç kaydına bağlanır, ödemeler ayrı kaydedilir.

Dört modülün sütun düzeyinde ayrıntılı şemaları aşağıdadır. Çizimler pgAdmin 4 ERD şemasından üretilmiştir; renkler modülleri gösterir (Modül 1 pembe, Modül 2 sarı, Modül 3 mavi, Modül 4 yeşil). Kesikli kenarlı kutular başka bir modüle ait, bağlam için gösterilen tablolardır. Tam şema `docs/er.png` ve `docs/er.pdf`, DBML kaynağı `docs/er.dbml` dosyasındadır.

![Modül 1: Kullanıcı, rol, yetki ve sistem](rapor_gorselleri/er_modul1_detay.png){width=92%}

![Modül 2: Katalog ve envanter](rapor_gorselleri/er_modul2_detay.png){width=100%}

![Modül 3: Dolaşım](rapor_gorselleri/er_modul3_detay.png){width=100%}

![Modül 4: Çalışma alanları ve okuma teşviki](rapor_gorselleri/er_modul4_detay.png){width=100%}

# 4. ER diyagramı açıklaması

Veri modeli 4 modülde toplam **28 tablodan** oluşur: kullanıcı, rol, yetki ve sistem (9 tablo), katalog ve envanter (6), dolaşım (6), çalışma alanları ve okuma teşviki (7). Üyeler, personel, yöneticiler ve katalogdaki yazarlar ayrı tablolarda değil tek bir Kullanicilar tablosunda tutulur; Kullanıcı–Rol–Yetki yapısı üç ana tabloyla (Kullanicilar, Roller, Yetkiler) ve onları bağlayan Rol_Yetkileri ara tablosuyla kurulmuştur. 6 çoka çok ilişkinin tamamı ara varlıkla çözülmüştür. Bir nüshanın aynı anda yalnızca bir açık ödünç kaydı olabilir ve üye başına aynı anda yalnızca bir aktif kütüphane kartı bulunabilir; bu kurallar kısmi benzersiz indekslerle sağlanır. Raflar–Kitap_Kopyalari, Hasar_Kayitlari–Odunc_Islemleri, Cezalar–Hasar_Kayitlari, Kitap_Rezervasyonlari–Kitap_Kopyalari ve Etkinlikler–Calisma_Salonlari ilişkilerinde bileşik yabancı anahtar kullanılmıştır; böylece birbirine bağlı iki bilgi (örneğin kopyanın şubesi ile rafın şubesi) tetikleyiciye gerek kalmadan tutarlı kalır. Okuma_Istatistikleri tablosu performans için bilinçli olarak türetilmiş bir özet tablodur ve ay sonunda yordamla doldurulur.

# 5. Veri modelinin kısa açıklaması

Model dört modülden oluşur. Merkezde Kullanicilar ve Kitap_Kopyalari vardır; aralarındaki çoka çok ilişki Odunc_Islemleri ara varlığıyla çözülür, uzatma, ceza, ödeme ve hasar kayıtları bu işleme bağlanır. Diğer çoka çok ilişkiler de (Kitap_Yazar, Kitap_Rezervasyonlari, Masa_Rezervasyonlari, Etkinlik_Katilimcilari, Rol_Yetkileri) ara varlıklarla kurulur. Üyelik kuralları, kategori ağacı, şube ve rol bilgisi ayrı tablolarda durduğu için aynı bilgi birden fazla yerde tekrarlanmaz.

| Modül | Tablolar |
|---|---|
| **1. Kullanıcı, rol, yetki ve sistem** (9) | Kullanicilar, Roller, Yetkiler, Rol_Yetkileri, Uyelik_Tipleri, Subeler, Kutuphane_Kartlari, Bildirimler, Denetim_Loglari |
| **2. Katalog ve envanter** (6) | Yayinevleri, Kategoriler, Kitaplar, Kitap_Yazar, Raflar, Kitap_Kopyalari |
| **3. Dolaşım** (6) | Odunc_Islemleri, Odunc_Uzatmalar, Kitap_Rezervasyonlari, Cezalar, Ceza_Odemeleri, Hasar_Kayitlari |
| **4. Çalışma alanları ve okuma teşviki** (7) | Calisma_Salonlari, Masalar, Masa_Rezervasyonlari, Etkinlikler, Etkinlik_Katilimcilari, Okuma_Istatistikleri, Ayin_Odulleri |

**Eski adlar:** Uyeler, Personel ve Yazarlar, Kullanicilar tablosunun rol filtreli görünümleri (VIEW) olarak korunur; bu sayede mevcut sorgular, yordamlar, tetikleyiciler ve testler değişmeden çalışır.

## Teknik tasarım kararları

- **Nüsha ayrımı:** Kitabın başlık bilgisi ile fiziksel nüsha ayrı tutulur.
- **Bileşik yabancı anahtarlar:** Birbirine bağlı iki bilginin tutarlılığı tetikleyiciye gerek kalmadan veritabanı düzeyinde sağlanır.
- **Kısmi benzersiz indeksler:** Bir nüshaya tek açık ödünç; üyeye tek aktif kart; bir ödünç için tek gecikme cezası; üye ve kitap için tek aktif rezervasyon.
- **Çakışma kısıtı (EXCLUDE, GiST):** Aynı masada, aynı üyede ve aynı salondaki etkinliklerde zaman aralığı çakışmaları veritabanı düzeyinde engellenir.
- **Saklı yordamlar:** Ödünç verme, iade, süre uzatma ve masa rezervasyonu tek işlem (transaction) olarak yürütülür; yarıda hata olursa hiçbir kayıt değişmez.
- **Kuralların veride tutulması:** Üyelik kuralları Uyelik_Tipleri tablosundadır; kodda sabit değer yoktur.
- **Kullanıcı–Rol–Yetki:** Üyeler, personel ve yazarlar tek Kullanicilar tablosunda toplanır; rol ve yetkiler Roller, Yetkiler ve Rol_Yetkileri tablolarıyla yönetilir, eski tablo adları görünüm olarak korunur.
- **Denetim:** Personel rolündeki kullanıcılar (Kullanicilar tablosunda rol 1-3) ve Uyelik_Tipleri üzerindeki değişiklikler tetikleyiciyle Denetim_Loglari'na yazılır; bu kayıtlar güncellenemez ve silinemez.

# 6. Modüllerin gerçekleştirilmesi

## 6.1 Modül 1: Kullanıcı, rol, yetki ve sistem

Bu modül dokuz tablodan oluşur (Kullanicilar, Roller, Yetkiler, Rol_Yetkileri, Uyelik_Tipleri, Subeler, Kutuphane_Kartlari, Bildirimler, Denetim_Loglari) ve diğer modüllerin dayandığı kişi, rol, şube ve kural bilgilerini tutar. Üyeler, personel, yöneticiler ve katalogdaki yazarlar tek bir Kullanicilar tablosunda toplanır; kişinin kim olduğunu rolü belirler (Roller: Yönetici, Kütüphaneci, Görevli, Yazar, Üye, Kullanıcı). Bir rolün yapabileceği işlemler Yetkiler tablosundaki dört yetkiyle (Create, Read, Update, Delete) tanımlanır; bir rolün birden çok yetkisi, bir yetkinin birden çok rolü olabildiği için bu ilişki Rol_Yetkileri ara tablosuyla çözülür ve v_kullanici_yetkileri görünümü bir kullanıcının rolünü ve yetkilerini tek sorguda gösterir. Role özgü alanlar (üyelik tipi, şube, doğum yılı gibi) boş olabilen sütunlardır; hangi rolde hangisinin dolu olması gerektiği CHECK kısıtlarıyla korunur. Uyeler, Personel ve Yazarlar adları Kullanicilar tablosunun rol filtreli görünümleri olarak korunmuştur; böylece diğer modüllerin sorguları, yordamları ve testleri değişmeden çalışır. Üyelik kuralları (kitap hakkı, ödünç süresi, ceza tutarı) kodda değil Uyelik_Tipleri tablosunda saklanır; veri bütünlüğü birincil ve yabancı anahtarlar ile UNIQUE ve CHECK kısıtlarıyla korunur. Üye başına tek aktif kart kuralı kısmi benzersiz indeksle sağlanır, personel rolündeki kullanıcılar ile Uyelik_Tipleri üzerindeki değişiklikler tetikleyiciyle Denetim_Loglari tablosuna yazılır ve bu kayıtlar güncellenip silinemez.

## 6.2 Modül 2: Katalog ve envanter

Modül 2, kütüphanenin kitap koleksiyonunu altı tabloda tutar: Yayinevleri, Kategoriler, Kitaplar, Kitap_Yazar, Raflar ve Kitap_Kopyalari. Yazarlar artık ayrı bir tablo değildir; Modül 1'deki Kullanicilar tablosunda Yazar rolüyle (hesabı olmayan kayıtlar) tutulur, Yazarlar adı ise bu tablonun görünümü olarak korunur ve Kitap_Yazar.yazar_id doğrudan Kullanicilar tablosuna bağlanır. Kitabın başlık bilgisi (Kitaplar) ile rafta duran fiziksel nüsha (Kitap_Kopyalari) bilinçli olarak ayrılmıştır; böylece her nüshanın durumu, rafı ve şubesi ayrı izlenir ve bir kitabın farklı şubelerde birden çok kopyası olabilir. Kitap ile yazar arasındaki çoka çok ilişki Kitap_Yazar ara tablosuyla çözülür, kategoriler ise kendine bağlı bir ağaç olarak (kök, alt ve yaprak kategori) tutulur. Raflar–Kitap_Kopyalari ilişkisinde bileşik yabancı anahtar (raf_id, sube_id) kullanılır; bir nüshanın şubesi ile rafının şubesi tetikleyiciye gerek kalmadan tutarlı kalır. ISBN ve nüsha barkodu benzersizdir, yayın yılı, sayfa sayısı ve nüsha durumu CHECK kısıtlarıyla korunur. Arama için v_kitap_arama (yazarlar tek hücrede, şube bazında mevcut kopya sayısı) ve v_kategori_agaci (recursive CTE) görünümleri ile kitap adı için GIN indeksi, yazar araması için ise Kullanicilar üzerinde yalnızca Yazar rolündeki kayıtları kapsayan kısmi indeksler hazırlanmıştır. Envanter yönetimi için v_envanter_ozet görünümü her kitabın şube bazında toplam, rafta ve ödünçte nüsha sayısını verir.

## 6.3 Modül 3: Dolaşım

Modül 3 ödünç, uzatma, rezervasyon, ceza, ödeme ve hasar süreçlerini altı tabloda yönetir: Odunc_Islemleri, Odunc_Uzatmalar, Kitap_Rezervasyonlari, Cezalar, Ceza_Odemeleri ve Hasar_Kayitlari. Bir nüshanın aynı anda yalnızca bir açık ödünç kaydı olabilmesi, bir ödünç için tek gecikme cezası bulunması ve bir üyenin aynı kitap için tek aktif rezervasyon yapabilmesi kısmi benzersiz indekslerle sağlanır. Hasar ve ceza kayıtlarının ilgili ödünç kaydıyla, rezervasyonda ayrılan nüshanın istenen kitapla eşleşmesi bileşik yabancı anahtarlarla garanti edilir. İş akışı saklı yordamlarla yürütülür: sp_odunc_ver kitap hakkını, ödenmemiş cezayı ve nüsha durumunu denetler; sp_iade_al iadeyi işler, gecikme varsa gecikme günü ile günlük ceza tutarının çarpımı kadar ceza oluşturur; sp_sure_uzat üyelik tipindeki uzatma sınırını denetler; sp_rezervasyon_kapat süresi dolan rezervasyonları kapatır ve nüshayı serbest bırakır. Kurallar koda gömülü değildir, Uyelik_Tipleri tablosundan okunur. v_geciken_kitaplar görünümü teslim tarihi geçmiş kayıtları gecikme günüyle listeler.

## 6.4 Modül 4: Çalışma alanları ve okuma teşviki

Bu modül yedi tablo içerir: Calisma_Salonlari, Masalar, Masa_Rezervasyonlari, Etkinlikler, Etkinlik_Katilimcilari, Okuma_Istatistikleri ve Ayin_Odulleri. Çalışma salonları, masa kullanımı ve rezervasyonları; ayrıca etkinlik katılımı, aylık okuma istatistikleri ve ödüller yönetilir. Salon, masa, rezervasyon ve etkinliklerin geçerliliği birincil/yabancı anahtarlar, UNIQUE ve CHECK kısıtlarıyla korunur. GiST dışlama kısıtları aynı masada veya üyede çakışan rezervasyonları, aynı salondaki çakışan planlı etkinlikleri engeller. Tetikleyiciler etkinlik kontenjanını salon kapasitesi ve mevcut kayıt sayısıyla karşılaştırır; etkinlik kayıtlarında kapasite aşımını önler. Aylık istatistikler üye-yıl-ay bazında tekilleştirilir; ödüller ilgili istatistik kaydına bağlanır. v_salon_doluluk görünümü salon doluluğunu anlık gösterir.

## 6.5 Çapraz modül görünümleri ve sorgular

Modül içi raporlama sorgularına ek olarak birden fazla modülü birleştiren görünümler (`sql/98_views.sql`: üye özeti, envanter özeti, geciken kitaplar, salon doluluğu) ve çapraz modül rapor sorguları (`sql/97_cross_queries.sql`: pencere fonksiyonu, CTE ve alt sorgu içerenler) yazılmıştır. Çapraz sorgular elle çalıştırılır ve kurulumun parçası değildir.

## 6.6 Roller ve yetkiler

Veritabanı düzeyinde üç rol tanımlıdır: `uye_rol` (katalogu okur, yalnızca kendi rezervasyonlarını yapar), `personel_rol` (ödünç, iade ve rezervasyon yordamlarını çalıştırır, hiçbir kaydı silemez) ve `yonetici_rol` (tam yetki). Üye ve personel rollerine şifre özeti (`sifre_hash`) sütunu kapalıdır; denetim kaydı yönetici dahil hiçbir rol tarafından değiştirilemez; üyenin kendi rezervasyonlarına erişimi satır düzeyi güvenlikle (RLS) sınırlanır. Ayrıntılı matris `docs/yetki_matrisi.md` dosyasındadır.

**Uygulama düzeyi roller (Kullanıcı–Rol–Yetki).** Veritabanı rollerine ek olarak veri düzeyinde de bir yetki modeli vardır: her kullanıcının bir rolü (Yönetici, Kütüphaneci, Görevli, Yazar, Üye, Kullanıcı), her rolün Rol_Yetkileri tablosu üzerinden bir yetki kümesi vardır. Yönetici Create, Read, Update ve Delete yetkilerinin tamamına, Kütüphaneci Create, Read ve Update'e, Görevli Read ve Update'e, Yazar, Üye ve Kullanıcı yalnızca Read'e sahiptir; v_kullanici_yetkileri görünümü bu eşleşmeyi kullanıcı bazında gösterir. Kavramsal olarak yonetici_rol Yönetici'ye, personel_rol Kütüphaneci ve Görevli'ye, uye_rol Üye'ye karşılık gelir. Üyenin kendi rezervasyonunu yapabilmesi bu matriste değil, yordamlar ve satır düzeyi güvenlik üzerinden verilir.

# 7. Kurulum ve testler

## 7.1 Kurulum

Tüm şema, mantık ve örnek veri tek komutla kurulur (PostgreSQL 16+):

```
createdb bagdat
psql -d bagdat -v ON_ERROR_STOP=1 -f sql/install.sql
```

`sql/install.sql` önce eklentileri (`btree_gist`, `pgcrypto`), sonra dört modülün tablolarını, ardından tetikleyici, yordam ve görünümleri, en son örnek verileri ve rolleri yükler. Mantığın veriden önce kurulması, örnek veri yüklenirken tetikleyicilerin de çalışmasını sağlar. Kurulum sonunda 28 tablo bulunur ve dosya hangi klasörden çalıştırılırsa çalıştırılsın doğru yolları çözer.

## 7.2 Test yaklaşımı

Testler ek kütüphane gerektirmeden yalnızca `psql` ve PL/pgSQL ile yazılmıştır. Her test dosyası bir işlem içinde çalışır ve sonunda `ROLLBACK` yapar; bu nedenle veritabanını kirletmez. Olumlu testler bir işlemin başarılı olduğunu, olumsuz (negatif) testler ise hatalı verinin beklenen hata koduyla reddedildiğini gösterir. `bash tests/run_all.sh` komutu veritabanını sıfırdan kurar, `install.sql`'i çalıştırır ve tüm test dosyalarını sırayla koşar; biri başarısız olursa sıfırdan farklı kodla çıkar.

| Alan | Test dosyası sayısı | Kapsam |
|---|---|---|
| Modül 1 | 9 | Tablolar, kısıtlar, denetim tetikleyicisi, rapor sorguları, çapraz sorgu ve görünüm testleri, negatif testler |
| Modül 2 | 5 | Tablolar, örnek veri bütünlüğü, görünümler, rapor sorguları, 53 negatif deneme |
| Modül 3 | 2 | Ödünç, iade, uzatma, rezervasyon ve ceza senaryoları (BAG-12), negatif testler |
| Modül 4 | 7 | Masa ve etkinlik kuralları, örnek veri, yordamlar, görünüm, negatif testler |
| Ortak | 5 | 28 tablo ve kurulum, roller ve yetkiler, ortak görünümler, çapraz sorgular, uçtan uca demo |
| **Toplam** | **28** | Son çalıştırmada tüm testler geçmiştir |

## 7.3 Kısıt test matrisi

Her UNIQUE, CHECK, NOT NULL, yabancı anahtar, EXCLUDE kısıtı ve tetikleyici için en az bir "reddedilmesi gereken" test vardır; kısıt, beklenen hata kodu ve test eşlemesi `docs/kisit_test_matrisi.md` dosyasında tablo hâlinde izlenir (dört modül için). Örneğin Modül 2'de 25 kısıt satırı 53 negatif denemeyle sınanmıştır. Uyeler, Personel ve Yazarlar adlarıyla yazılmış testler, görünümler üzerinden Kullanicilar tablosunun kısıtlarını sınar.

# 8. Performans ölçümü

İndekslerin gerçekten fark yarattığı, ana veritabanı yerine ayrı bir veritabanında `generate_series` ile üretilen geçici büyük veri (100 bin ile 200 bin satır) üzerinde `EXPLAIN (ANALYZE, BUFFERS)` ile ölçülmüştür. Her ölçüm bir ısınma turundan sonra 5 kez çalıştırılmış, medyan süre alınmıştır. Üretici betik `sql/96_perf.sql` dosyasındadır; veri depoya konmaz.

| Modül | Sorgu | İndekssiz | İndeksli | Hızlanma | İndeks |
|---|---|---|---|---|---|
| 1 | Bir üyenin okunmamış bildirimleri (200 bin satır) | Seq Scan, 20,1 ms | Bitmap Index Scan, 0,006 ms | yaklaşık 3000 kat | kısmi indeks (okundu_mu = false), 48 kB |
| 1 | Bir kaydın denetim geçmişi (200 bin satır) | Seq Scan, 16,1 ms | Index Scan, 0,005 ms | yaklaşık 3000 kat | (tablo_adi, kayit_id), 3216 kB |
| 2 | Kitap adında alt metin araması, nadir (100 bin satır) | Seq Scan, 341,5 ms | Bitmap Index Scan, 0,020 ms | binlerce kat (süre 1 ms'nin altına iner) | pg_trgm GIN, 4896 kB |
| 2 | Kitap adında alt metin araması, yaygın (5000 eşleşme) | Seq Scan, 350,3 ms | Bitmap Index Scan, 21,4 ms | yaklaşık 16 kat | pg_trgm GIN, 4896 kB |
| 3 | Geciken açık ödünçler (100 bin satır, 93 eşleşme) | Seq Scan, 14,7 ms | Bitmap Index Scan, 0,044 ms | yaklaşık 330 kat | kısmi indeks (açık kayıtlar), 16 kB |
| 4 | Masa ve tarih aralığı rezervasyonları (100 bin satır) | `docs/performans.md` Modül 4 bölümüne bakınız | | | B-tree (masa_id, baslangic_saati) |

Sonuçlar, doğru seçilmiş indekslerin (özellikle yalnızca küçük bir alt kümeyi kapsayan kısmi indekslerin) sorgu süresini büyüklük sıralarıyla düşürdüğünü, bedelinin ise küçük bir ek disk alanı ve yazma sırasında indeksin güncellenmesi olduğunu göstermektedir. Modül 1 ölçümü Linux (PostgreSQL 16.15), Modül 2 ve 3 ölçümleri Windows (PostgreSQL 17.10, Intel Core i7-13620H, 32 GB RAM) ortamında yapılmıştır; süreler makineye göre değişir, plan türleri ve oranlar benzer kalır. Ayrıntılı tablolar ve yorumlar `docs/performans.md` dosyasındadır (Modül 1 ölçümü de bu dosyaya taşınmıştır).

# 9. Uçtan uca demo senaryosu

`docs/demo_senaryosu.sql` projenin tüm parçalarının birlikte çalıştığını tek bir akışta gösterir. Senaryo temiz kurulumdan sonra çalıştırılır, her adımın altında beklenen çıktı yorumla yazılıdır ve `tests/ortak/BAG-29_test.sql` senaryoyu tek işlemde çalıştırıp sonuçları yorumdaki beklentilerle karşılaştırır. Senaryonun tamamı tek bir demo üyesiyle (`demo@ornek.invalid`; Öğrenci üyelik tipi: 15 gün ödünç, 3 uzatma hakkı, günlük ceza 1,50 TL) yürür.

1. **Üyelik:** yeni üye kaydı (Üye rolüyle Kullanicilar tablosuna) ve aktif kütüphane kartı.
2. **Katalog:** `v_kitap_arama` ile kitap arama; yazar ve şube bazında mevcut nüsha sayısı.
3. **Ödünç ve uzatma:** `sp_odunc_ver` ile ödünç verme, `sp_sure_uzat` ile süre uzatma (Öğrenci tipinin 3 uzatma hakkı kullanılır), hak bitince dördüncü uzatma denemesinin reddedilmesi.
4. **Gecikme, ceza ve ödeme:** gecikmiş iade (`sp_iade_al`), gecikme cezasının oluşması, cezası ödenmemiş üyeye yeni ödünç verilmemesi, ceza ödemesi ve yeniden ödünç alabilme.
5. **Alan:** `sp_masa_rezervasyon_olustur` ile masa rezervasyonu ve çakışan ikinci rezervasyonun `exclusion_violation` ile reddedilmesi.
6. **Etkinlik ve teşvik:** `sp_etkinlik_kayit_ol` ile etkinlik kaydı, ay sonu istatistik (`sp_aylik_istatistik_guncelle`) ve ayın ödülleri (`sp_ayin_odullerini_ver`).

Sunumda gösterilecek SQL adımları, söylenecek cümleler ve ön kontrol listesi `docs/BAG-24_sunum_demo_akisi.md` ve `docs/BAGDAT-56_alan_etkinlik_demo.md` dosyalarındadır.

# 10. Örnek veri ve kaynakçası

- **Katalog verisi:** 100 kitap, 45 yazar, 10 yayınevi ve 214 nüsha. Kitap başlıkları, yazarlar ve basım yılları bilinen gerçek eserlere dayanır ve ekip tarafından elle derlenmiştir; hiçbir dış veri setinden dosya kopyalanmamıştır. ISBN numaraları, sayfa sayıları ve yayınevi eşleştirmesi örnek amaçlı **üretilmiş** değerlerdir, gerçek değildir. Veri `tools/uret_katalog.py` ile sabit tohum kullanılarak tekrar üretilebilir.
- **Üye ve personel verisi:** Gerçek kişilere ait değildir; üretilmiştir. E-postalar var olmayan alan adlarını (`ornek.invalid`) kullanır, şifre alanı sahte özet (hash) dizesidir.
- **Dolaşım ve alan verisi:** Ödünç, rezervasyon, ceza, masa, etkinlik ve istatistik kayıtları SQL ile üretilmiştir; tarih kuralları kısıt ve testlerle doğrulanır.
- Veri dosyalarının kaynağı ve dönüştürme adımları `data/README.md` dosyasında belirtilir.

# 11. Sonuç

BAĞDAT, bir kütüphanenin üyelik, katalog, dolaşım, çalışma alanı ve etkinlik süreçlerini tek bir PostgreSQL şemasında, 28 tabloyla, kullanıcıları Kullanıcı–Rol–Yetki yapısında toplayarak ve veri bütünlüğünü uygulama koduna bırakmadan veritabanı düzeyinde sağlayarak gerçekleştirmiştir. Bileşik yabancı anahtarlar, kısmi benzersiz indeksler, GiST dışlama kısıtları, tetikleyiciler ve saklı yordamlar sayesinde tanımlanan üç temel sorun (takip edilemeyen nüsha, görülemeyen doluluk, belirsiz hasar sorumluluğu) veritabanı kurallarıyla çözülmüştür. Tüm şema tek komutla kurulabilir, 28 test dosyasıyla doğrulanır ve performans ölçümleriyle desteklenir.

**Olası geliştirmeler:** `pg_cron` ile rezervasyon kapatma ve ay sonu istatistik görevlerinin otomatik zamanlanması, kitap önerisi için okuma geçmişi analizi, uygulama katmanında (web ya da mobil) bu şemanın kullanılması ve tablo bölümleme ile çok büyük ödünç geçmişinin yönetilmesi.

# Kaynakça ve ekler

- PostgreSQL Global Development Group. *PostgreSQL Documentation* (CREATE INDEX, EXCLUDE constraints, row-level security, PL/pgSQL, `pg_trgm`, `btree_gist`).
- Silberschatz, A., Korth, H. F. ve Sudarshan, S. *Database System Concepts*. McGraw-Hill.
- Elmasri, R. ve Navathe, S. B. *Fundamentals of Database Systems*. Pearson.
- Proje depoları ve belgeler: `README.md`, `docs/er.dbml`, `docs/er.png`, `docs/kisit_test_matrisi.md`, `docs/yetki_matrisi.md`, `docs/performans.md`, `docs/demo_senaryosu.sql`, `data/README.md`.
