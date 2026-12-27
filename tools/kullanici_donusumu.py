#!/usr/bin/env python3
"""Kullanıcı/Rol/Yetki dönüşümü: Modül 1 dışındaki dosyalardaki bağlantıları Kullanicilar'a çevirir.

Önce sql/01_modul1/01_ddl.sql, 02_seed.sql ve 03_logic.sql dosyaları yeni sürümleriyle değiştirilmiş olmalıdır.
Kullanım (depo kökünden):  python tools/kullanici_donusumu.py
Betik tekrar çalıştırılabilir; bulamadığı bir metni "UYARI" olarak yazar ve devam eder. Hiçbir test dosyasını değiştirmez.
"""
import os, re, sys

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
UTF = 'utf-8'
degisen, uyarilar = [], []

def oku(yol):
    with open(yol, 'rb') as f:
        ham = f.read().decode(UTF)
    return ham, ('\r\n' if '\r\n' in ham else '\n')

def yaz(yol, metin):
    with open(yol, 'wb') as f:
        f.write(metin.encode(UTF))

def sqller():
    for kok, dizinler, dosyalar in os.walk(os.path.join(KOK, 'sql')):
        if 'arsiv_sqlite' in kok:
            continue
        for d in dosyalar:
            if d.endswith('.sql'):
                yield os.path.join(kok, d)

# 1) Yabancı anahtarlar: Uyeler / Personel / Yazarlar artık görünüm; çocuk tablolar Kullanicilar'a bağlanır.
FK = [
    (re.compile(r'REFERENCES\s+Uyeler\b(?:\s*\(\s*uye_id\s*\))?', re.I),       'REFERENCES Kullanicilar (kullanici_id)'),
    (re.compile(r'REFERENCES\s+Personel\b(?:\s*\(\s*personel_id\s*\))?', re.I), 'REFERENCES Kullanicilar (kullanici_id)'),
    (re.compile(r'REFERENCES\s+Yazarlar\b(?:\s*\(\s*yazar_id\s*\))?', re.I),    'REFERENCES Kullanicilar (kullanici_id)'),
]
YENI_M1 = os.path.normpath(os.path.join(KOK, 'sql', '01_modul1', '01_ddl.sql'))
for yol in sqller():
    if os.path.normpath(yol) == YENI_M1:
        continue
    metin, _ = oku(yol)
    yeni, toplam = metin, 0
    for desen, karsilik in FK:
        yeni, n = desen.subn(karsilik, yeni)
        toplam += n
    if toplam:
        yaz(yol, yeni)
        degisen.append(f'{os.path.relpath(yol, KOK)}: {toplam} yabancı anahtar Kullanicilar\'a çevrildi')

# 2) Modül 2 DDL: Yazarlar artık görünüm; tablo tanımı ve DROP satırı kaldırılır.
yol = os.path.join(KOK, 'sql', '02_modul2', '01_ddl.sql')
if os.path.exists(yol):
    metin, _ = oku(yol)
    yeni = re.sub(r'DROP TABLE IF EXISTS Yazarlar\s+CASCADE;[ \t]*\r?\n', '', metin)
    yeni = re.sub(r'(?s)-- Yazarlar:.*?CREATE TABLE Yazarlar \(.*?\r?\n\);[ \t]*\r?\n\s*', '', yeni)
    if yeni != metin:
        yaz(yol, yeni)
        degisen.append('sql/02_modul2/01_ddl.sql: Yazarlar tablosu kaldırıldı (artık Modül 1 görünümü)')
    elif re.search(r'CREATE TABLE Yazarlar', metin, re.I):
        uyarilar.append('sql/02_modul2/01_ddl.sql içinde Yazarlar tablosu bulundu ama kaldırılamadı: elle silin')

# 3) Modül 2 mantık dosyası: görünüm üzerine indeks kurulamaz; indeksler Kullanicilar'a (yalnızca yazar satırlarına) kurulur.
yol = os.path.join(KOK, 'sql', '02_modul2', '03_logic.sql')
if os.path.exists(yol):
    metin, _ = oku(yol)
    yeni = metin
    yeni = re.sub(r'ON Yazarlar \(lower\(soyad\), lower\(ad\)\);', 'ON Kullanicilar (lower(soyad), lower(ad)) WHERE rol_id = 4;', yeni)
    yeni = re.sub(r"ON Yazarlar USING gin \(\(ad \|\| '' '' \|\| soyad\) gin_trgm_ops\)'", "ON Kullanicilar USING gin ((ad || '' '' || soyad) gin_trgm_ops) WHERE rol_id = 4'", yeni)
    if yeni != metin:
        yaz(yol, yeni)
        degisen.append('sql/02_modul2/03_logic.sql: Yazarlar indeksleri Kullanicilar (rol_id = 4) üzerine alındı')
    if re.search(r'ON\s+Yazarlar\b', yeni, re.I):
        uyarilar.append('sql/02_modul2/03_logic.sql içinde hâlâ "ON Yazarlar" var: görünüm üzerine indeks kurulamaz')

# 4) Modül 2 örnek verisi (ve üreticisi): Yazarlar görünüm olduğundan TRUNCATE listesinden çıkar, DELETE ile boşaltılır.
for goreli in (os.path.join('sql', '02_modul2', '02_seed.sql'), os.path.join('tools', 'uret_katalog.py')):
    yol = os.path.join(KOK, goreli)
    if not os.path.exists(yol):
        continue
    metin, _ = oku(yol)
    eski = 'TRUNCATE Kitap_Kopyalari, Raflar, Kitap_Yazar, Kitaplar, Yazarlar, Kategoriler, Yayinevleri RESTART IDENTITY CASCADE;'
    yeni_satir = ('TRUNCATE Kitap_Kopyalari, Raflar, Kitap_Yazar, Kitaplar, Kategoriler, Yayinevleri RESTART IDENTITY CASCADE;'
                  + ('\\n' if goreli.endswith('.py') else '\n') + 'DELETE FROM Yazarlar;')
    if eski in metin:
        yaz(yol, metin.replace(eski, yeni_satir))
        degisen.append(f'{goreli}: Yazarlar TRUNCATE listesinden çıkarıldı, DELETE FROM Yazarlar eklendi')
    elif 'DELETE FROM Yazarlar' not in metin:
        uyarilar.append(f'{goreli}: Yazarlar için TRUNCATE satırı bulunamadı; TRUNCATE ... Yazarlar görünümde çalışmaz, elle düzeltin')

# 5) Roller ve yetkiler: şifre özeti sütunu Kullanicilar'da da kapatılır.
yol = os.path.join(KOK, 'sql', '99_roles.sql')
if os.path.exists(yol):
    metin, _ = oku(yol)
    if re.search(r"ARRAY\['uyeler',\s*'personel',\s*'kullanicilar'\]", metin):
        pass  # zaten dönüştürülmüş
    else:
        m = re.search(r"ARRAY\['uyeler',\s*'personel'\]", metin)
        if m:
            yaz(yol, metin.replace(m.group(0), "ARRAY['uyeler', 'personel', 'kullanicilar']", 1))
            degisen.append("sql/99_roles.sql: 'kullanicilar' şifre özeti kısıtlamasına eklendi")
        else:
            uyarilar.append("sql/99_roles.sql: ARRAY['uyeler', 'personel'] bulunamadı; Kullanicilar tablosunda sifre_hash personel_rol'e kapalı olmalı, elle bakın")

# 6) Elle bakılacaklar: görünümde çalışmayan komutlar.
tehlikeli = [
    (re.compile(r'TRUNCATE[^;]*\b(Uyeler|Personel|Yazarlar)\b', re.I | re.S), 'TRUNCATE (görünümde çalışmaz)'),
    (re.compile(r'DROP\s+TABLE[^;]*\b(Uyeler|Personel|Yazarlar)\b', re.I | re.S), 'DROP TABLE (görünüm için DROP VIEW gerekir)'),
    (re.compile(r'ALTER\s+TABLE\s+(Uyeler|Personel|Yazarlar)\b', re.I), 'ALTER TABLE (görünümde çalışmaz)'),
    (re.compile(r'CREATE\s+(UNIQUE\s+)?INDEX[^;]*\bON\s+(Uyeler|Personel|Yazarlar)\b', re.I | re.S), 'CREATE INDEX (görünüme kurulamaz)'),
    (re.compile(r'COMMENT\s+ON\s+TABLE\s+(Uyeler|Personel|Yazarlar)\b', re.I), 'COMMENT ON TABLE'),
]
bakilacak = []
for taban in ('sql', 'tests', 'docs'):
    for kok, _, dosyalar in os.walk(os.path.join(KOK, taban)):
        if 'arsiv_sqlite' in kok:
            continue
        for d in dosyalar:
            if not d.endswith('.sql') and not d.endswith('.md'):
                continue
            yol = os.path.join(kok, d)
            if os.path.normpath(yol) == YENI_M1:
                continue
            metin, _ = oku(yol)
            for desen, ad in tehlikeli:
                for m in desen.finditer(metin):
                    satir = metin.count('\n', 0, m.start()) + 1
                    bakilacak.append(f'{os.path.relpath(yol, KOK)}:{satir}  {ad}')

print('== Değiştirilenler')
print('\n'.join('  ' + s for s in degisen) or '  (değişiklik yok)')
if uyarilar:
    print('\n== UYARI (elle düzeltin)')
    print('\n'.join('  ' + s for s in uyarilar))
if bakilacak:
    print('\n== Elle bakılacaklar (görünümde çalışmayan komutlar)')
    print('\n'.join('  ' + s for s in bakilacak))
print('\nSonraki adım: bash tests/run_all.sh > ../run_all_sonuc.txt 2>&1 ; tail -n 40 ../run_all_sonuc.txt')
sys.exit(1 if uyarilar else 0)
