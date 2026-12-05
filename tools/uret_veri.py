# BAG-30: Üye ve personel örnek verisi (Faker tr_TR, sabit tohum).
# Kullanım (depo kökünden):  pip install faker  &&  python3 tools/uret_veri.py
# Çıktı: data/uyeler.csv (60 satır), data/personel.csv (8 satır). Aynı tohum = aynı çıktı.
# Gerçek kişi verisi KULLANILMAZ; e-postalar ornek.bagdat.test alanındadır (var olmayan alan adı).
import csv, hashlib, os, random
from datetime import date
from faker import Faker

SEED = 42
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
fake = Faker('tr_TR'); Faker.seed(SEED); random.seed(SEED)
ASCII = str.maketrans('çğıöşüÇĞİÖŞÜ', 'cgiosuCGIOSU')

def eposta(ad, soyad, i):
    temiz = lambda s: ''.join(c for c in s.translate(ASCII).lower() if c.isalnum())
    return f"{temiz(ad)}.{temiz(soyad)}{i}@ornek.bagdat.test"

def sahte_hash(e):  # düz şifre değil; sahte hash dizesi
    return 'sahte$' + hashlib.sha256(f"{e}:{SEED}".encode()).hexdigest()

UYELIK_TIPLERI = ['Öğrenci', 'Akademisyen', 'Misafir']
with open(os.path.join(ROOT, 'data', 'uyeler.csv'), 'w', encoding='utf-8', newline='') as f:
    w = csv.writer(f)
    w.writerow(['ad', 'soyad', 'eposta', 'telefon', 'dogum_tarihi', 'uyelik_tipi', 'sube_sira', 'kayit_tarihi', 'sifre_hash'])
    for i in range(1, 61):
        ad, soyad = fake.first_name(), fake.last_name()
        e = eposta(ad, soyad, i)
        tip = random.choices(UYELIK_TIPLERI, weights=[70, 20, 10])[0]
        dogum = fake.date_between(date(1970, 1, 1), date(2006, 12, 31))
        kayit = fake.date_between(date(2025, 9, 1), date(2026, 6, 30))
        w.writerow([ad, soyad, e, fake.phone_number(), dogum.isoformat(), tip, (i - 1) % 3 + 1, kayit.isoformat(), sahte_hash(e)])

# Personel: 1 yönetici, 2 kütüphaneci (yöneticiye bağlı), 5 görevli (kütüphanecilere bağlı)
rows = []
for i in range(1, 9):
    ad, soyad = fake.first_name(), fake.last_name()
    rol = 'Yönetici' if i == 1 else ('Kütüphaneci' if i <= 3 else 'Görevli')
    ust = None if i == 1 else (rows[0]['eposta'] if i <= 3 else rows[1 + (i % 2)]['eposta'])
    e = eposta(ad, soyad, 900 + i)
    rows.append(dict(ad=ad, soyad=soyad, eposta=e, telefon=fake.phone_number(), rol_adi=rol,
                     sube_sira=(i - 1) % 3 + 1, ust_eposta=ust or '',
                     ise_baslama_tarihi=fake.date_between(date(2020, 1, 1), date(2025, 8, 31)).isoformat(),
                     sifre_hash=sahte_hash(e)))
with open(os.path.join(ROOT, 'data', 'personel.csv'), 'w', encoding='utf-8', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
print('data/uyeler.csv ve data/personel.csv yazıldı')
