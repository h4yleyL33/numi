#!/usr/bin/env bash
# Jalankan flutter test per file dengan batas waktu, catat log + ringkasan.
# Dipakai untuk mengisi bukti Actual Results workbook pengujian Numi.
cd /e/belajar/rpl/numi/app || exit 1
LOG=../docs/04-pengujian/log
mkdir -p "$LOG"
SUMMARY="$LOG/ringkasan-jalan.tsv"
: > "$SUMMARY"
printf 'file\texit\twaktu\tbaris_terakhir\n' >> "$SUMMARY"

for f in $(find test -name '*_test.dart' | sort); do
  name=$(echo "$f" | sed 's|^test/||; s|/|__|g; s|\.dart$||')
  start=$(date +%s)
  timeout 300 flutter test --no-pub --reporter expanded "$f" > "$LOG/${name}.log" 2>&1
  code=$?
  end=$(date +%s)
  last=$(tr -d '\r' < "$LOG/${name}.log" | grep -v '^$' | tail -1)
  printf '%s\t%s\t%ss\t%s\n' "$f" "$code" "$((end-start))" "$last" >> "$SUMMARY"
  echo "DONE $f code=$code $((end-start))s"
done
echo ALLDONE
