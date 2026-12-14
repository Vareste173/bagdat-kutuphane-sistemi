#!/usr/bin/env bash
# BAG-20 | Tüm testleri tek komutla çalıştırır.
# Adımlar: test veritabanını siler ve yeniden oluşturur, sql/install.sql'i kurar,
# tests/modul*/ ve tests/ortak/ altındaki her .sql dosyasını sırayla çalıştırır.
# Biri başarısız olsa da kalanlar çalışır; sonda özet yazılır. Hepsi geçerse çıkış kodu 0, değilse 1'dir.
# Kullanım (depo kökünden veya herhangi bir yerden):  bash tests/run_all.sh
# Ayarlar (isteğe bağlı): DB=bagdat_test  PGHOST, PGPORT, PGUSER, PGPASSWORD (psql ortam değişkenleri)
set -u

# Testler (örn. BAG-4) depo kök klasöründen çalışmalıdır.
cd "$(dirname "$0")/.."
DB="${DB:-bagdat_test}"

echo "== Veritabani sifirlaniyor: $DB"
dropdb --if-exists "$DB" || { echo "HATA: veritabani silinemedi"; exit 1; }
createdb -T template0 -E UTF8 "$DB" || { echo "HATA: veritabani olusturulamadi"; exit 1; }

echo "== install.sql"
if ! psql -d "$DB" -v ON_ERROR_STOP=1 -q -f sql/install.sql; then
    echo "KURULUM BASARISIZ: sql/install.sql hata verdi"
    exit 1
fi

gecen=0
kalan=()
for f in tests/modul*/*.sql tests/ortak/*.sql; do
    [ -f "$f" ] || continue
    echo "== $f"
    if psql -d "$DB" -v ON_ERROR_STOP=1 -q -f "$f"; then
        gecen=$((gecen + 1))
    else
        kalan+=("$f")
    fi
done

echo
echo "Gecen: $gecen   Basarisiz: ${#kalan[@]}"
if [ "${#kalan[@]}" -gt 0 ]; then
    printf 'BASARISIZ: %s\n' "${kalan[@]}"
    exit 1
fi
echo "TUM TESTLER GECTI"
