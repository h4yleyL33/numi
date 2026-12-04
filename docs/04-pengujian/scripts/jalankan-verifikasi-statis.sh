#!/usr/bin/env bash
# Pemeriksaan statis & build: analyze, build web, probe file proses.
cd /e/belajar/rpl/numi/app || exit 1
LOG=../docs/04-pengujian/log
mkdir -p "$LOG"

start=$(date +%s)
timeout 300 flutter analyze --no-pub > "$LOG/verifikasi-analyze.log" 2>&1
echo -e "analyze\t$?\t$(( $(date +%s) - start ))s\t$(tr -d '\r' < "$LOG/verifikasi-analyze.log" | tail -1)"

start=$(date +%s)
timeout 600 flutter build web --no-pub > "$LOG/verifikasi-build-web.log" 2>&1
echo -e "build-web\t$?\t$(( $(date +%s) - start ))s\t$(tr -d '\r' < "$LOG/verifikasi-build-web.log" | tail -1)"

start=$(date +%s)
timeout 300 dart run tool/verifikasi_checkpoint_proses.dart > "$LOG/verifikasi-proses.log" 2>&1
echo -e "proses\t$?\t$(( $(date +%s) - start ))s\t$(tr -d '\r' < "$LOG/verifikasi-proses.log" | tail -1)"
echo ALLDONE
