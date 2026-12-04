#!/usr/bin/env bash
# Regenerate per-step evidence and insert into Numi workbook.
# Run from repository root or any directory. Back up workbook before changes.
set -euo pipefail
ROOT="/e/belajar/rpl/numi"
PY="C:/Users/Khalee/AppData/Local/Programs/Python/Python312/python.exe"
S="C:/Users/Khalee/AppData/Local/hermes/cache/scratch"
cd "$ROOT"
"$PY" "$S/bikin_bukti_langkah.py"
"$PY" "$S/kuantisasi_bukti.py"
"$PY" "$S/lengkapi_step4.py"
"$PY" "$S/sisip_bukti_langkah.py"
"$PY" -c "import zipfile,openpyxl,collections; p=r'$ROOT/docs/04-pengujian/Numi-Test-Case-Workbook-v1.xlsx'; z=zipfile.ZipFile(p); print('zip_test=',z.testzip(),'media=',sum(n.startswith('xl/media/') for n in z.namelist())); w=openpyxl.load_workbook(p); s=[x for x in w.worksheets if x.title.startswith('Test Case')]; print('case_sheets=',len(s),'images=',sum(len(x._images) for x in s))"
