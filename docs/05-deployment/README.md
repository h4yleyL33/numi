# Deployment Numi - Pertemuan 12

Format terbaru: seluruh enam halaman memakai A4 potret sesuai permintaan pengguna. Diagram deployment diperkecil proporsional agar muat dalam margin; diagram alur tetap pada halaman potret. Judul, jarak paragraf, label penjelasan, biodata dan keterangan gambar diseragamkan. PDF akhir diekspor langsung dari Google Docs; ukuran keenam halaman dikonfirmasi potret, halaman diagram yang berubah diperiksa secara visual, dan isi teks tetap sama. `build_pdf.py` adalah generator draf awal, bukan pembentuk format Google Docs terbaru.

Dokumen tugas berisi deployment diagram Android/Firebase, penjelasan node dan komunikasi, alur rilis, empat fase deployment, strategi ring-based, pemantauan, serta pemulihan. Kondisi QA dibedakan dari rencana produksi/CI otomatis/pilot.

- [Dokumen Google yang dapat diedit](https://docs.google.com/document/d/1RAnrYnF9bVOvuhQZT4pfvgeQYNf3rCQhLtn83nVVcE4/edit).
- [PDF tugas enam halaman](../../output/pdf/240003_240009_247001_240007_240045_Deployment%20Diagram.pdf).
- [Deployment diagram PNG](deployment-numi.png), [sumber PlantUML](deployment-numi.puml).
- [Alur rilis PNG](alur-rilis-numi.png), [sumber PlantUML](alur-rilis-numi.puml).

Nama PDF mengikuti enam digit terakhir NPM dalam urutan README tim: 240003, 240009, 247001, 240007, 240045. Biodata diperiksa pada README cabang `codex/init-development` di GitHub.

Materi sumber: `E:/download/[MATERI PERTEMUAN 12].pptx`, dibaca dengan MinerU lokal (doc `c4af7ee`, tier flash, 37 slide). Rujukan utama: slide 19, 21-28, 30-32 dan 36. Dokumen Google diisi melalui konektor Google Drive; isi, enam judul, lima NPM, dan dua gambar diperiksa melalui pembacaan balik. PDF dibuat dari `deployment-content.json` dengan `build_pdf.py` dan diperiksa melalui render seluruh halaman; halaman alur dibuat portrait agar label terbaca. Pengumpulan ke Classroom dilakukan PM, belum dijalankan oleh pekerjaan ini.
