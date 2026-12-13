# Yetki matrisi (BAG-22)

Roller `NOLOGIN` rollerdir; uygulama/kullanıcı hesapları bu rollerin üyesi yapılır (`GRANT personel_rol TO ayse;`) ya da `SET ROLE` ile geçilir.

| Nesne | uye_rol | personel_rol | yonetici_rol |
|---|---|---|---|
| Kitaplar, Yazarlar, Kitap_Yazar, Kategoriler, Yayinevleri, Raflar, Subeler | SELECT | SELECT | Tam yetki |
| Kitap_Kopyalari | SELECT | SELECT, UPDATE | Tam yetki |
| v_kitap_arama, v_kategori_agaci | SELECT | SELECT | Tam yetki |
| Calisma_Salonlari, Masalar, Etkinlikler, Uyelik_Tipleri | SELECT | SELECT | Tam yetki (Uyelik_Tipleri güncelleme dahil) |
| Uyeler | SELECT (sifre_hash hariç) | SELECT (sifre_hash hariç) | Tam yetki |
| Personel | - | SELECT (sifre_hash hariç) | Tam yetki |
| Odunc_Islemleri, Odunc_Uzatmalar, Cezalar, Ceza_Odemeleri, Hasar_Kayitlari | - | SELECT, INSERT, UPDATE (silme yok) | Tam yetki |
| Masa_Rezervasyonlari, Kitap_Rezervasyonlari | Yalnızca kendi satırları: SELECT, INSERT, UPDATE (RLS) | Tümü: SELECT, INSERT, UPDATE | Tam yetki |
| Etkinlik_Katilimcilari | Yalnızca kendi satırları: SELECT, INSERT (RLS) | Tümü: SELECT, INSERT, UPDATE | Tam yetki |
| Bildirimler | - | SELECT, INSERT, UPDATE | Tam yetki |
| Denetim_Loglari | - | Erişim yok | Yalnızca SELECT, INSERT (UPDATE/DELETE yok: denetim izi korunur) |
| sp_odunc_ver, sp_iade_al, sp_sure_uzat | - | EXECUTE | EXECUTE |
| sp_masa_rezervasyon_olustur, sp_etkinlik_kayit_ol | EXECUTE | EXECUTE | EXECUTE |
| sp_rezervasyon_kapat, sp_aylik_istatistik_guncelle | - | - | EXECUTE |

**Notlar**
- Yordamlar varsayılan olarak `PUBLIC`'e açıktır; `99_roles.sql` bunu kaldırıp yalnızca yukarıdaki rollere verir.
- Satır düzeyi güvenlik (RLS) için oturumda üye numarası tanımlanır: `SET bagdat.uye_id = '42'; SET ROLE uye_rol;`.
- Tablo sahibi ve süper kullanıcı RLS'den muaftır.
- Yordamlar çağıranın yetkisiyle çalışıyorsa (SECURITY DEFINER değilse) ilgili tablolara yazma yetkisi yukarıdaki gibi verilmiştir.

## Ek güvenlik kuralları (yukarıdakiyle çelişirse bunlar geçerli)
- Ödünç, iade, uzatma, masa ve etkinlik fonksiyonları SECURITY DEFINER çalışır.
- Üye, masa ve etkinlik için sp_uye_masa_rezerve_et ve sp_uye_etkinlige_kayit kullanır.
- Üye yalnızca 'Beklemede' kitap rezervasyonu açar; rezervasyonlarını yalnızca 'İptal' yapabilir.
- Varsayım: bagdat.uye_id değerini uygulama ayarlar; üyeye doğrudan veritabanı erişimi verilmez.
