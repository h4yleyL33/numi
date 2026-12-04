import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';

const outDir = path.resolve(
  'C:/Users/LENOVO/Downloads/RPL Prak/numi/docs/02-perancangan/uml/final-2026-12-04',
);
const svgDir = path.join(outDir, 'svg');
const pngDir = path.join(outDir, 'png');
fs.mkdirSync(svgDir, { recursive: true });
fs.mkdirSync(pngDir, { recursive: true });

const CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe';

const esc = (s) =>
  String(s)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');

const baseHeader = (w, h, title) => `<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">
  <defs>
    <marker id="arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
      <path d="M 0 1 L 10 5 L 0 9 z" fill="#111111"/>
    </marker>
    <marker id="open-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse">
      <path d="M 1 1 L 9 5 L 1 9" fill="none" stroke="#111111" stroke-width="1.4"/>
    </marker>
    <marker id="diamond" viewBox="0 0 12 10" refX="1" refY="5" markerWidth="9" markerHeight="8" orient="auto">
      <path d="M 1 5 L 6 1 L 11 5 L 6 9 z" fill="#111111"/>
    </marker>
    <style>
      text { font-family: Arial, Helvetica, sans-serif; fill: #111111; }
      .title { font-size: 16px; font-weight: 700; }
      .h2 { font-size: 13px; font-weight: 700; }
      .body { font-size: 11.5px; font-weight: 400; }
      .small { font-size: 10.5px; font-weight: 400; }
      .mono { font-family: Consolas, "Courier New", monospace; font-size: 10.5px; }
      .box { fill: #FFFFFF; stroke: #111111; stroke-width: 1.4; }
      .box-dash { fill: #FFFFFF; stroke: #111111; stroke-width: 1.2; stroke-dasharray: 5 4; }
      .line { fill: none; stroke: #111111; stroke-width: 1.3; }
      .line-dash { fill: none; stroke: #111111; stroke-width: 1.2; stroke-dasharray: 5 4; }
    </style>
  </defs>
  <rect x="0" y="0" width="${w}" height="${h}" fill="#FFFFFF"/>
  <text x="${w / 2}" y="28" text-anchor="middle" class="title">${esc(title)}</text>
`;

const textLines = (x, y, lines, { cls = 'body', anchor = 'middle', lh = 15 } = {}) =>
  lines
    .map(
      (ln, i) =>
        `<text x="${x}" y="${y + i * lh}" text-anchor="${anchor}" class="${cls}">${esc(ln)}</text>`,
    )
    .join('\n');

const actor = (x, y, label) => `
  <g>
    <circle cx="${x}" cy="${y}" r="11" class="box"/>
    <line x1="${x}" y1="${y + 11}" x2="${x}" y2="${y + 40}" class="line"/>
    <line x1="${x - 16}" y1="${y + 21}" x2="${x + 16}" y2="${y + 21}" class="line"/>
    <line x1="${x}" y1="${y + 40}" x2="${x - 14}" y2="${y + 60}" class="line"/>
    <line x1="${x}" y1="${y + 40}" x2="${x + 14}" y2="${y + 60}" class="line"/>
    <text x="${x}" y="${y + 77}" text-anchor="middle" class="h2">${esc(label)}</text>
  </g>
`;

const oval = (cx, cy, rx, ry, lines) => `
  <ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" class="box"/>
  ${textLines(cx, cy - ((lines.length - 1) * 14) / 2 + 4, lines, { cls: 'body', lh: 14 })}
`;

const rectBox = (x, y, w, h, lines, { rx = 0, cls = 'body', boldFirst = false, dash = false } = {}) => {
  const bCls = dash ? 'box-dash' : 'box';
  const startY = y + h / 2 - ((lines.length - 1) * 15) / 2 + 4;
  return `
  <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rx}" class="${bCls}"/>
  ${lines
    .map(
      (ln, i) =>
        `<text x="${x + w / 2}" y="${startY + i * 15}" text-anchor="middle" class="${
          boldFirst && i === 0 ? 'h2' : cls
        }">${esc(ln)}</text>`,
    )
    .join('\n')}`;
};

const pkgBox = (x, y, w, h, name, items) => `
  <rect x="${x}" y="${y - 20}" width="${Math.max(90, name.length * 8.5 + 22)}" height="20" class="box"/>
  <text x="${x + 10}" y="${y - 6}" class="h2">${esc(name)}</text>
  <rect x="${x}" y="${y}" width="${w}" height="${h}" class="box"/>
  ${textLines(x + 12, y + 20, items, { cls: 'small', anchor: 'start', lh: 15 })}
`;

const tableBox = (x, y, w, title, fields) => {
  const h = 28 + fields.length * 16 + 10;
  return {
    h,
    svg: `
  <rect x="${x}" y="${y}" width="${w}" height="${h}" class="box"/>
  <line x1="${x}" y1="${y + 26}" x2="${x + w}" y2="${y + 26}" class="line"/>
  <text x="${x + w / 2}" y="${y + 18}" text-anchor="middle" class="h2">${esc(title)}</text>
  ${textLines(x + 10, y + 43, fields, { cls: 'mono', anchor: 'start', lh: 16 })}
`,
  };
};

// 1. Use Case Diagram
function buildUseCase() {
  const w = 980, h = 680;
  let s = baseHeader(w, h, 'Use Case Diagram Aplikasi Numi');
  s += `<rect x="190" y="52" width="560" height="600" class="box"/>`;
  s += `<text x="470" y="74" text-anchor="middle" class="h2">Aplikasi Numi</text>`;

  s += actor(85, 160, 'Wali');
  s += actor(85, 430, 'Siswa');
  s += rectBox(795, 165, 155, 68, ['<<system>>', 'Firebase Auth &', 'Cloud Firestore'], { boldFirst: false });

  const ucs = [
    { id: 'u1', x: 355, y: 120, rx: 120, ry: 23, t: ['Masuk Akun Google (UC-014)'], actor: 'wali', ext: true },
    { id: 'u2', x: 355, y: 180, rx: 125, ry: 23, t: ['Kelola Profil Anak (UC-008)'], actor: 'wali', ext: false },
    { id: 'u3', x: 355, y: 240, rx: 138, ry: 23, t: ['Sinkronisasi & Konflik Cloud (UC-015)'], actor: 'wali', ext: true },
    { id: 'u4', x: 355, y: 300, rx: 142, ry: 23, t: ['Laporan, Audio & Gerbang Wali (UC-016)'], actor: 'wali', ext: false },
    { id: 'u5', x: 355, y: 370, rx: 128, ry: 23, t: ['Kerjakan Tes Diagnostik (UC-001)'], actor: 'siswa', ext: false },
    { id: 'u6', x: 355, y: 430, rx: 132, ry: 23, t: ['Lihat Peta & Jalur Belajar (UC-002/009)'], actor: 'siswa', ext: false },
    { id: 'u7', x: 355, y: 490, rx: 138, ry: 23, t: ['Intro, Lesson & Umpan Balik (UC-003/004)'], actor: 'siswa', ext: false },
    { id: 'u8', x: 355, y: 550, rx: 126, ry: 23, t: ['Kerjakan Mastery Test (UC-005)'], actor: 'siswa', ext: false },
    { id: 'u9', x: 355, y: 610, rx: 142, ry: 23, t: ['Progres, Reward & Lemari (UC-006/010/017)'], actor: 'siswa', ext: false },
  ];

  // Shared right-side included use cases
  s += oval(635, 420, 95, 24, ['Lanjutkan Sesi', '(UC-011)']);
  s += oval(635, 500, 95, 24, ['Gunakan Bantuan', 'Visual/Audio (UC-012)']);

  for (const u of ucs) {
    s += oval(u.x, u.y, u.rx, u.ry, u.t);
    const ax = 112;
    const ay = u.actor === 'wali' ? 190 : 460;
    s += `<line x1="${ax}" y1="${ay}" x2="${u.x - u.rx}" y2="${u.y}" class="line"/>`;
    if (u.ext) {
      s += `<line x1="${u.x + u.rx}" y1="${u.y}" x2="795" y2="199" class="line"/>`;
    }
  }
  // Dashed include/extend links
  s += `<line x1="483" y1="370" x2="545" y2="412" class="line-dash" marker-end="url(#open-arrow)"/>`;
  s += `<line x1="493" y1="490" x2="542" y2="430" class="line-dash" marker-end="url(#open-arrow)"/>`;
  s += `<line x1="481" y1="550" x2="548" y2="438" class="line-dash" marker-end="url(#open-arrow)"/>`;
  s += `<text x="530" y="395" class="small">&lt;&lt;extend&gt;&gt;</text>`;
  s += `<line x1="493" y1="495" x2="540" y2="500" class="line-dash" marker-end="url(#open-arrow)"/>`;
  s += `<text x="500" y="534" class="small">&lt;&lt;extend&gt;&gt;</text>`;

  s += `</svg>`;
  return { name: '01-usecase', w, h, svg: s };
}

// 2. Activity Diagram
function buildActivity() {
  const w = 960, h = 780;
  let s = baseHeader(w, h, 'Activity Diagram Alur Belajar Numi');
  const lanes = [
    { name: 'Wali', x: 30, w: 280 },
    { name: 'Siswa', x: 310, w: 310 },
    { name: 'Sistem Numi', x: 620, w: 310 },
  ];
  for (const l of lanes) {
    s += `<rect x="${l.x}" y="52" width="${l.w}" height="700" class="box"/>`;
    s += `<line x1="${l.x}" y1="84" x2="${l.x + l.w}" y2="84" class="line"/>`;
    s += `<text x="${l.x + l.w / 2}" y="73" text-anchor="middle" class="h2">${l.name}</text>`;
  }

  // Start node
  s += `<circle cx="170" cy="108" r="8" fill="#111111"/>`;
  s += rectBox(75, 134, 190, 42, ['Login Akun Google'], { rx: 14 });
  s += rectBox(60, 200, 220, 46, ['Pilih / Buat Profil Anak', '(Nama & Kelas 1-6)'], { rx: 14 });
  s += `<line x1="170" y1="116" x2="170" y2="134" class="line" marker-end="url(#arrow)"/>`;
  s += `<line x1="170" y1="176" x2="170" y2="200" class="line" marker-end="url(#arrow)"/>`;

  // Decision in Sistem: Diagnostik selesai?
  s += `<path d="M 775 202 L 805 223 L 775 244 L 745 223 Z" class="box"/>`;
  s += `<text x="775" y="195" text-anchor="middle" class="small">Diagnostik selesai?</text>`;
  s += `<line x1="280" y1="223" x2="745" y2="223" class="line" marker-end="url(#arrow)"/>`;

  // Branch Belum -> Siswa Kerjakan Diagnostik
  s += rectBox(350, 275, 230, 46, ['Kerjakan Tes Diagnostik', '(Maks 12 soal, tanpa feedback)'], { rx: 14 });
  s += `<path d="M 775 244 L 775 298 L 580 298" class="line" marker-end="url(#arrow)"/>`;
  s += `<text x="680" y="290" class="small">[Belum]</text>`;

  // Sistem simpan BuktiSkill
  s += rectBox(655, 345, 240, 46, ['Simpan Checkpoint, BuktiSkill', '& Buka Akses Topik di Peta'], { rx: 14 });
  s += `<path d="M 465 321 L 465 368 L 655 368" class="line" marker-end="url(#arrow)"/>`;
  // Branch Sudah -> straight to Peta
  s += `<path d="M 805 223 L 908 223 L 908 430 L 580 430" class="line" marker-end="url(#arrow)"/>`;
  s += `<text x="860" y="216" class="small">[Sudah]</text>`;

  // Peta Samudra Angka
  s += rectBox(350, 407, 230, 46, ['Buka Peta Samudra Angka', '(Ketuk MAIN atau Pulau)'], { rx: 14 });
  s += `<path d="M 775 391 L 775 430 L 580 430" class="line" marker-end="url(#arrow)"/>`;

  // Intro & Lesson
  s += rectBox(345, 480, 240, 50, ['Intro Pulau & Kerjakan Lesson', '(Kenalan Interaktif + Latihan >=3/5)'], { rx: 14 });
  s += `<line x1="465" y1="453" x2="465" y2="480" class="line" marker-end="url(#arrow)"/>`;

  // Sistem beri feedback langsung & simpan XP
  s += rectBox(655, 482, 240, 46, ['Beri Umpan Balik Langsung,', 'Simpan Checkpoint & XP'], { rx: 14 });
  s += `<line x1="585" y1="505" x2="655" y2="505" class="line" marker-end="url(#arrow)"/>`;

  // Mastery Test
  s += rectBox(350, 560, 230, 46, ['Kerjakan Mastery Test', '(5 soal baru, pembahasan ditunda)'], { rx: 14 });
  s += `<path d="M 775 528 L 775 583 L 580 583" class="line" marker-end="url(#arrow)"/>`;
  s += `<text x="678" y="575" class="small">[2 Lesson selesai]</text>`;

  // Decision 5/5 mandiri
  s += `<path d="M 775 618 L 805 639 L 775 660 L 745 639 Z" class="box"/>`;
  s += `<text x="775" y="611" text-anchor="middle" class="small">5/5 mandiri?</text>`;
  s += `<path d="M 465 606 L 465 639 L 745 639" class="line" marker-end="url(#arrow)"/>`;

  // Ya -> Bukti awal + jadwal +5 hari
  s += rectBox(645, 682, 260, 48, ['Catat Bukti Awal, Jadwal +5 Hari,', 'Buka Pulau Berikut & Sinkron Cloud'], { rx: 14 });
  s += `<line x1="775" y1="660" x2="775" y2="682" class="line" marker-end="url(#arrow)"/>`;
  s += `<text x="783" y="675" class="small">[Ya]</text>`;

  // Tidak -> kembali ke Lesson remedial
  s += `<path d="M 745 639 L 325 639 L 325 505 L 345 505" class="line" marker-end="url(#arrow)"/>`;
  s += `<text x="332" y="631" class="small">[Tidak: Remedial Latihan]</text>`;

  // End node
  s += `<circle cx="465" cy="706" r="10" class="box"/>`;
  s += `<circle cx="465" cy="706" r="5.5" fill="#111111"/>`;
  s += `<line x1="645" y1="706" x2="476" y2="706" class="line" marker-end="url(#arrow)"/>`;

  s += `</svg>`;
  return { name: '02-activity', w, h, svg: s };
}

// Helper for Sequence Diagrams
function buildSequence(fileName, title, lifelines, messages, frames = [], height = 560) {
  const w = 960;
  let s = baseHeader(w, height, title);
  const colW = (w - 80) / lifelines.length;
  const xs = lifelines.map((_, i) => 40 + colW * i + colW / 2);

  lifelines.forEach((name, i) => {
    const x = xs[i];
    s += rectBox(x - 86, 52, 172, 38, name.split('\n'), { boldFirst: true });
    s += `<line x1="${x}" y1="90" x2="${x}" y2="${height - 24}" class="line-dash"/>`;
  });

  for (const f of frames) {
    s += `<rect x="${f.x}" y="${f.y}" width="${f.w}" height="${f.h}" class="box"/>`;
    s += `<rect x="${f.x}" y="${f.y}" width="${Math.max(54, f.tag.length * 7.5 + 16)}" height="20" class="box"/>`;
    s += `<text x="${f.x + 8}" y="${f.y + 14}" class="h2">${esc(f.tag)}</text>`;
    if (f.cond) {
      s += `<text x="${f.x + Math.max(60, f.tag.length * 7.5 + 24)}" y="${f.y + 14}" class="small">${esc(f.cond)}</text>`;
    }
    if (f.elseY) {
      s += `<line x1="${f.x}" y1="${f.elseY}" x2="${f.x + f.w}" y2="${f.elseY}" class="line-dash"/>`;
      s += `<text x="${f.x + 12}" y="${f.elseY + 15}" class="small">${esc(f.elseCond)}</text>`;
    }
  }

  for (const m of messages) {
    const x1 = xs[m.from], x2 = xs[m.to];
    const cls = m.ret ? 'line-dash' : 'line';
    const mk = m.ret ? 'url(#open-arrow)' : 'url(#arrow)';
    if (x1 === x2) {
      s += `<path d="M ${x1} ${m.y} L ${x1 + 42} ${m.y} L ${x1 + 42} ${m.y + 18} L ${x1} ${m.y + 18}" class="${cls}" marker-end="${mk}"/>`;
      s += `<text x="${x1 + 48}" y="${m.y + 12}" class="small">${esc(m.label)}</text>`;
    } else {
      s += `<line x1="${x1}" y1="${m.y}" x2="${x2}" y2="${m.y}" class="${cls}" marker-end="${mk}"/>`;
      const mx = (x1 + x2) / 2;
      s += `<text x="${mx}" y="${m.y - 6}" text-anchor="middle" class="small">${esc(m.label)}</text>`;
    }
  }

  s += `</svg>`;
  return { name: fileName, w, h: height, svg: s };
}

// 3. Sequence Diagnostik
const seqDiag = () =>
  buildSequence(
    '03-seq-diagnostic',
    'Sequence Diagram Tes Diagnostik',
    ['DiagnosticScreen', 'NumiController', 'DiagnosticEngine', 'Sembast Lokal'],
    [
      { from: 0, to: 1, y: 122, label: '1. mulaiDiagnostic(kelas)' },
      { from: 1, to: 2, y: 152, label: '2. buatBlokAwal(PaketKelas)' },
      { from: 2, to: 1, y: 180, label: '3. CheckpointDiagnostic (2 butir)', ret: true },
      { from: 1, to: 3, y: 208, label: '4. simpan(DataBelajar)' },
      { from: 0, to: 1, y: 270, label: '5. jawabDiagnostic(id, cmdId, jawaban)' },
      { from: 1, to: 3, y: 298, label: '6. simpan checkpoint per jawaban' },
      { from: 1, to: 2, y: 332, label: '7. blok lengkap -> evaluasi naik/turun fase' },
      { from: 2, to: 1, y: 360, label: '8. blok berikut (maks 6 topik) / selesai', ret: true },
      { from: 0, to: 1, y: 422, label: '9. finalisasiDiagnostic(id)' },
      { from: 1, to: 3, y: 452, label: '10. simpan BuktiSkill, AksesMateri & riwayat' },
      { from: 1, to: 0, y: 482, label: '11. tampilkan DiagnosticResult & Pembahasan', ret: true },
    ],
    [{ x: 60, y: 232, w: 840, h: 150, tag: 'loop', cond: '[tiap jawaban hingga blok terakhir <= 12 soal]' }],
    530,
  );

// 4. Sequence Lesson & Mastery
const seqLearn = () =>
  buildSequence(
    '04-seq-lesson-mastery',
    'Sequence Diagram Lesson dan Mastery Test',
    ['Lesson / MasteryScreen', 'NumiController', 'ProgressService', 'Sembast Lokal'],
    [
      { from: 0, to: 1, y: 120, label: '1. mulaiSesi(topikId / lessonId)' },
      { from: 1, to: 3, y: 148, label: '2. simpan snapshot 5 soal baru' },
      { from: 0, to: 1, y: 206, label: '3. jawabLesson(cmdId, jawaban)' },
      { from: 1, to: 3, y: 234, label: '4. simpan jawaban (menungguLanjut = true)' },
      { from: 1, to: 0, y: 262, label: '5. tampilkan umpan balik / PenjelasanInteraktif', ret: true },
      { from: 0, to: 1, y: 290, label: '6. lanjutLesson(cmdId) -> simpan posisi' },
      { from: 0, to: 1, y: 356, label: '7. jawabMastery(cmdId, jawaban) [tanpa feedback]' },
      { from: 1, to: 3, y: 384, label: '8. simpan checkpoint per jawaban (1..5)' },
      { from: 0, to: 1, y: 440, label: '9. finalisasiSesi()' },
      { from: 1, to: 2, y: 468, label: '10. hitung XP, level, streak & lencana' },
      { from: 1, to: 3, y: 496, label: '11. simpan BuktiSkill (jika 5/5) & hasil 1x' },
      { from: 1, to: 0, y: 524, label: '12. tampilkan HasilSesiView & PembahasanSesi', ret: true },
    ],
    [
      {
        x: 60,
        y: 170,
        w: 840,
        h: 240,
        tag: 'alt',
        cond: '[Konteks = Lesson]',
        elseY: 318,
        elseCond: '[Konteks = Mastery Test]',
      },
    ],
    570,
  );

// 5. Sequence Auth, Checkpoint & Cloud Sync
const seqAuth = () =>
  buildSequence(
    '05-seq-auth-sync',
    'Sequence Diagram Login Wali, Checkpoint, dan Sinkronisasi Cloud',
    ['AkunApp / ProfilScreen', 'FirebaseAkunRepo', 'LocalProfilRepo\n(Sembast)', 'FirestoreProfilRepo'],
    [
      { from: 0, to: 1, y: 120, label: '1. masukGoogle()' },
      { from: 1, to: 0, y: 148, label: '2. perubahanAkun(AkunWali uid)', ret: true },
      { from: 0, to: 2, y: 178, label: '3. buka DB lokal numi-wali-v1-<uid>' },
      { from: 0, to: 2, y: 208, label: '4. pilih profil & simpan checkpoint lokal' },
      { from: 0, to: 2, y: 266, label: '5. kirimKeCloud() tiap 30 dtk / tarik manual' },
      { from: 2, to: 3, y: 294, label: '6. transaksi CAS (versi SHA-256, dasar)' },
      { from: 3, to: 2, y: 348, label: '7a. sukses -> perbarui dasar lokal', ret: true },
      { from: 3, to: 2, y: 406, label: '7b. versi bentrok -> simpan KonflikProfil', ret: true },
      { from: 2, to: 0, y: 434, label: '8. tampilkan dialog Pakai cloud / perangkat ini', ret: true },
      { from: 0, to: 2, y: 464, label: '9. cadangkan kedua versi ke cadangan-konflik & selesaikan' },
    ],
    [
      { x: 55, y: 230, w: 850, h: 256, tag: 'opt', cond: '[Izin sinkronisasi cloud aktif]' },
      {
        x: 90,
        y: 314,
        w: 790,
        h: 162,
        tag: 'alt',
        cond: '[Revisi cocok]',
        elseY: 368,
        elseCond: '[Revisi bentrok]',
      },
    ],
    525,
  );

// 6. Hierarki Menu
function buildNavHierarki() {
  const w = 980, h = 500;
  let s = baseHeader(w, h, 'Hierarki Menu Aplikasi Numi');
  s += rectBox(390, 56, 200, 42, ['AkunApp (Akar)'], { boldFirst: true });

  const lvl1 = [
    { x: 60, w: 190, t: ['01a Login Google', '(MasukScreen)'] },
    { x: 280, w: 210, t: ['01b Pilih & Kelola Profil', '(Sinkron & Konflik Cloud)'] },
    { x: 520, w: 200, t: ['01-08 Alur Awal', '(Splash, Cerita, Diagnostik)'] },
    { x: 750, w: 190, t: ['09 Peta Samudra Angka', '(Beranda Tunggal)'] },
  ];
  for (const n of lvl1) {
    s += rectBox(n.x, 146, n.w, 48, n.t, { boldFirst: n.x === 750 });
    s += `<path d="M 490 98 L 490 122 L ${n.x + n.w / 2} 122 L ${n.x + n.w / 2} 146" class="line"/>`;
  }

  // Children of 09 Peta Samudra Angka
  const lvl2 = [
    { x: 40, w: 200, t: ['10 Pesan Maskot', '(Overlay 7 detik)'], dash: true },
    { x: 265, w: 220, t: ['11 Sheet Topik', '(Prasyarat, Lesson, Mastery)'] },
    { x: 510, w: 210, t: ['19 Progres Anak', '(XP, Streak, 8 Lencana)'] },
    { x: 745, w: 195, t: ['19a Lemari Petualang', '(18 Item Gratis)'] },
  ];
  for (const n of lvl2) {
    s += rectBox(n.x, 252, n.w, 48, n.t, { dash: !!n.dash });
    s += `<path d="M 845 194 L 845 224 L ${n.x + n.w / 2} 224 L ${n.x + n.w / 2} 252" class="line"/>`;
  }

  // Children of 11 Sheet Topik
  const lvl3a = [
    { x: 60, w: 170, t: ['11a Intro Pulau', '(2 ketukan opsional)'] },
    { x: 250, w: 195, t: ['12-15 Lesson', '(Kenalan, Soal, Hasil)'] },
    { x: 465, w: 195, t: ['16-18 Mastery Test', '(Pembuka, 5 Soal, Hasil)'] },
  ];
  for (const n of lvl3a) {
    s += rectBox(n.x, 366, n.w, 48, n.t);
    s += `<path d="M 375 300 L 375 334 L ${n.x + n.w / 2} 334 L ${n.x + n.w / 2} 366" class="line"/>`;
  }

  // Children of 19 Progres Anak
  s += rectBox(695, 366, 235, 52, ['20a Gerbang Wali -> 20 Ruang Wali', '(Bukti, Cek Ulang +5h, Audio, Reset)'], { dash: true });
  s += `<path d="M 615 300 L 615 334 L 812 334 L 812 366" class="line"/>`;

  s += `<text x="40" y="468" class="small">Catatan: Navigasi utama tidak memakai tab bawah. Tombol MAIN, pil Progres, pil Lemari, dan bar Ruang Wali diakses langsung dari Peta.</text>`;
  s += `</svg>`;
  return { name: '06-nav-hierarki', w, h, svg: s };
}

// 7. Alur Navigasi
function buildNavAlur() {
  const w = 980, h = 540;
  let s = baseHeader(w, h, 'Alur Navigasi Antarlayar Numi');

  const box = (x, y, bw, bh, t, bold = false, dash = false) =>
    rectBox(x, y, bw, bh, t, { rx: 8, boldFirst: bold, dash });

  // Row 1: Auth & Onboarding
  s += box(30, 68, 130, 44, ['01a Login Google']);
  s += box(195, 68, 145, 44, ['01b Pilih Profil']);
  s += box(375, 68, 120, 44, ['01 Splash']);
  s += box(530, 68, 175, 44, ['02-05 Cerita & Profil', '(Konfirmasi Kelas 1-6)']);
  s += box(740, 68, 200, 44, ['06-08 Tes Diagnostik', '(Intro, <=12 Soal, Hasil)']);

  s += `<line x1="160" y1="90" x2="195" y2="90" class="line" marker-end="url(#arrow)"/>`;
  s += `<line x1="340" y1="90" x2="375" y2="90" class="line" marker-end="url(#arrow)"/>`;
  s += `<line x1="495" y1="90" x2="530" y2="90" class="line" marker-end="url(#arrow)"/>`;
  s += `<line x1="705" y1="90" x2="740" y2="90" class="line" marker-end="url(#arrow)"/>`;

  // Row 2: Hub 09 Peta
  s += `<rect x="355" y="176" width="270" height="54" rx="10" fill="#FFFFFF" stroke="#111111" stroke-width="2.4"/>`;
  s += textLines(490, 199, ['09 Peta Samudra Angka', '(Hub Utama: MAIN, Pulau, Pil Atas)'], { cls: 'h2', lh: 16 });
  s += `<path d="M 840 112 L 840 148 L 490 148 L 490 176" class="line" marker-end="url(#arrow)"/>`;
  s += `<path d="M 435 112 L 435 176" class="line-dash" marker-end="url(#arrow)"/>`;
  s += `<text x="342" y="152" class="small">[Sudah diagnostik]</text>`;

  // Overlay 10 Mascot
  s += box(685, 180, 180, 44, ['10 Pesan Maskot', '(Overlay 7 dtk)'], false, true);
  s += `<line x1="625" y1="202" x2="685" y2="202" class="line-dash" marker-end="url(#open-arrow)"/>`;

  // Left from Peta: Bar Ruang Wali -> 01b
  s += box(65, 180, 205, 44, ['Bar Ruang Wali', '(Gerbang Wali -> 01b)'], false, true);
  s += `<line x1="355" y1="202" x2="270" y2="202" class="line" marker-end="url(#arrow)"/>`;
  s += `<path d="M 167 180 L 167 132 L 267 132 L 267 112" class="line" marker-end="url(#arrow)"/>`;

  // Row 3: Branches from Peta
  s += box(40, 294, 210, 48, ['11 Sheet Topik', '(Ketuk Pulau)']);
  s += box(300, 294, 205, 48, ['11a Intro Pulau', '(2 ketukan, Lewati t=0)']);
  s += box(555, 294, 175, 48, ['19 Progres Anak', '(Pil kiri-atas)']);
  s += box(765, 294, 180, 48, ['19a Lemari Petualang', '(Pil kanan-atas)']);

  s += `<path d="M 430 230 L 430 262 L 145 262 L 145 294" class="line" marker-end="url(#arrow)"/>`;
  s += `<path d="M 470 230 L 470 262 L 402 262 L 402 294" class="line" marker-end="url(#arrow)"/>`;
  s += `<path d="M 520 230 L 520 262 L 642 262 L 642 294" class="line" marker-end="url(#arrow)"/>`;
  s += `<path d="M 560 230 L 560 262 L 855 262 L 855 294" class="line" marker-end="url(#arrow)"/>`;
  s += `<line x1="250" y1="318" x2="300" y2="318" class="line" marker-end="url(#arrow)"/>`;

  // Row 4: Lesson, Mastery, Ruang Wali
  s += box(40, 412, 235, 54, ['12-15 Lesson', '(Kenalan, 5 Soal + Feedback, Hasil)']);
  s += box(310, 412, 235, 54, ['16-18 Mastery Test', '(Pembuka, 5 Soal, Hasil & Bahas)']);
  s += box(585, 412, 270, 54, ['20a Gerbang Wali -> 20 Ruang Wali', '(Bukti, Cek Ulang +5h, Audio, Reset)']);

  s += `<path d="M 145 342 L 145 412" class="line" marker-end="url(#arrow)"/>`;
  s += `<path d="M 402 342 L 402 378 L 195 378 L 195 412" class="line" marker-end="url(#arrow)"/>`;
  s += `<path d="M 402 342 L 402 412" class="line" marker-end="url(#arrow)"/>`;
  s += `<path d="M 642 342 L 642 378 L 720 378 L 720 412" class="line" marker-end="url(#arrow)"/>`;

  s += `<text x="40" y="505" class="small">Setiap layar hasil (15, 17, 18), Progres (19), dan Lemari (19a) kembali ke 09 Peta Samudra Angka. Tombol X menyimpan checkpoint.</text>`;
  s += `</svg>`;
  return { name: '07-nav-alur', w, h, svg: s };
}

// 8. Package Diagram
function buildPackages() {
  const w = 960, h = 580;
  let s = baseHeader(w, h, 'Package Diagram Arsitektur Aplikasi Numi (app/lib/)');

  s += pkgBox(345, 76, 270, 62, 'bootstrap (3 berkas)', [
    'main.dart, app.dart,',
    'firebase_options.dart',
  ]);
  s += pkgBox(45, 200, 405, 118, 'features (14 subpaket, 40 berkas)', [
    'account, onboarding, diagnostic, home, skill_map,',
    'adventure, lesson, mastery, quiz, feedback,',
    'interactive, mascot, progress, wardrobe',
  ]);
  s += pkgBox(515, 200, 400, 118, 'state (2 berkas)', [
    'NumiController (NotifierProvider, FIFO disk-first)',
    'PreferensiPetualanganController',
    'Provider layanan & isolasi ProviderScope per profil',
  ]);
  s += pkgBox(45, 390, 275, 134, 'domain (6 berkas)', [
    'DiagnosticEngine',
    'SkillMapService',
    'LearningPathService',
    'ProgressService',
    'CompanionService',
    'KatalogLemariPetualang',
  ]);
  s += pkgBox(348, 390, 275, 134, 'data (31 berkas)', [
    'content/ (7: topik, lesson, paket, soal)',
    'models/ (13: Siswa, DataBelajar,',
    '  BuktiSkill, SesiSoal, Soal, Jawaban)',
    'repositories/ (11: Akun, Sembast,',
    '  Firestore, PreferensiPetualangan)',
  ]);
  s += pkgBox(650, 390, 265, 134, 'core (21 berkas)', [
    'audio/ (SoLoud, TTS, normalisasi)',
    'config/ (AppConfig)',
    'theme/ (NumiTema, NumiWarna)',
    'utils/ (tanggal)',
    'widgets/ & widgets/latar/ (15 berkas)',
  ]);

  // Dashed <<import>> arrows
  const imp = (x1, y1, x2, y2, lx, ly) =>
    `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" class="line-dash" marker-end="url(#open-arrow)"/>` +
    (lx ? `<text x="${lx}" y="${ly}" class="small">&lt;&lt;import&gt;&gt;</text>` : '');

  s += imp(420, 138, 280, 180, 265, 160);
  s += imp(540, 138, 680, 180, 625, 160);
  s += imp(450, 258, 515, 258, 452, 248);
  s += imp(180, 318, 180, 370, 186, 350);
  s += imp(360, 318, 440, 370, 325, 344);
  s += imp(580, 318, 250, 370, 0, 0);
  s += imp(660, 318, 520, 370, 610, 350);
  s += imp(800, 318, 800, 370, 806, 350);
  s += imp(320, 456, 348, 456, 0, 0);
  s += imp(650, 476, 623, 476, 0, 0);

  s += `<text x="45" y="556" class="small">Catatan: Garis putus-putus menyatakan ketergantungan impor Dart aktual (termasuk impor lintas-lapis data &lt;-&gt; domain dan core -&gt; data).</text>`;
  s += `</svg>`;
  return { name: '08-packages', w, h, svg: s };
}

// 9. ERD / Database Schema
function buildErd() {
  const w = 1000, h = 680;
  let s = baseHeader(w, h, 'Desain Skema Database dan Penyimpanan Aktual Numi');

  // Region 1: Cloud Firestore
  s += `<rect x="28" y="48" width="944" height="148" class="box-dash"/>`;
  s += `<text x="42" y="68" class="h2">1. Cloud Firestore (proyek numi-imun, asia-southeast2 - sinkronisasi opsional)</text>`;
  const tWali = tableBox(48, 82, 260, 'wali/{uid}', [
    'PK uid: string (Firebase UID)',
    '   versi: int (1)',
  ]);
  const tProfil = tableBox(380, 82, 565, 'wali/{uid}/profil/{profilId}', [
    'PK profilId: string ("profil-<micros>")',
    '   versi: string (SHA-256 hex 64 karakter dari DataBelajar)',
    '   dasar: string | null (revisi induk untuk CAS transaksi)',
    '   data: map (snapshot utuh DataBelajar versi 5)',
  ]);
  s += tWali.svg + tProfil.svg;
  s += `<line x1="308" y1="126" x2="380" y2="126" class="line"/>`;
  s += `<text x="315" y="118" class="small">1</text><text x="355" y="118" class="small">0..*</text>`;

  // Region 2: Embedded DataBelajar v5 (Firestore & Sembast 'wali')
  s += `<rect x="28" y="214" width="944" height="266" class="box"/>`;
  s += `<text x="42" y="234" class="h2">2. Agregat Tertanam DataBelajar (versi: 5) - Disimpan Atomik di Sembast Lokal &amp; Firestore</text>`;

  const b1 = tableBox(44, 248, 212, 'Siswa (1)', [
    'id, nama, waliUid',
    'kelas: int (1..6)',
    'dibuatPada: ISO-8601',
    '(usia/kelompok: null)',
  ]);
  const b2 = tableBox(274, 248, 224, 'BuktiSkill (0..12)', [
    'topikId, skillId',
    'status: indikasiLatihan|',
    '  indikasiSiap|buktiAwal',
    'benar, total, bantuan',
    'sumberSesi, waktu',
    'versiKebijakan, versiButir[]',
  ]);
  const b3 = tableBox(516, 248, 212, 'AksesMateri (0..12)', [
    'topikId: string',
    'terbuka: bool',
    'tersedia: bool',
    'alasan: string',
  ]);
  const b4 = tableBox(746, 248, 212, 'Checkpoint & SesiSoal', [
    'sesiDiagnostic (0..1)',
    'sesiLesson (0..24)',
    'sesiMastery (0..12)',
    'soal[], jawaban[], hasil',
    'menungguLanjut, mulaiPada',
  ]);
  const b5 = tableBox(44, 386, 444, 'Progres & Gamifikasi pada DataBelajar', [
    'xp: int   |   progresLesson[]: LessonProgress (selesai, skorTerbaik)',
    'hasilDiagnostic[]: DiagnosticResult   |   hasilMastery[]: MasteryResult',
    'lencana[]: SiswaLencana   |   streakLog[]: StreakLog   |   pesanMaskot[<=50]',
  ]);
  const b6 = tableBox(516, 386, 442, 'Jawaban (riwayatJawaban <= 300 & SesiSoal.jawaban)', [
    'soalId, topikId, skillId, jawaban, benar, waktu',
    'konteks: diagnostic|lesson|mastery, versiButir, bantuan: int',
  ]);
  s += b1.svg + b2.svg + b3.svg + b4.svg + b5.svg + b6.svg;

  // Region 3: Local-only stores + Static Dart catalogs
  s += `<rect x="28" y="498" width="464" height="158" class="box-dash"/>`;
  s += `<text x="42" y="518" class="h2">3. Store Lokal Perangkat (Tidak Disinkron ke Cloud)</text>`;
  const l1 = tableBox(44, 530, 214, 'Sembast Lokal (per UID)', [
    'store "wali" (cache profil)',
    'store "sinkron-profil" (CAS)',
    'store "cadangan-konflik"',
    'store "preferensi-petualangan"',
  ]);
  const l2 = tableBox(270, 530, 208, 'SharedPreferences', [
    'izinCloud (per UID)',
    'numi.audio.* (7 kunci:',
    '  mute, bgm, sfx, suara)',
    'cadangan migrasi demo',
  ]);
  s += l1.svg + l2.svg;

  s += `<rect x="510" y="498" width="462" height="158" class="box-dash"/>`;
  s += `<text x="524" y="518" class="h2">4. Katalog Konten Statis (Kode Dart app/lib/data/content/)</text>`;
  const c1 = tableBox(526, 530, 430, 'Katalog Kurikulum & Generator Lokal (Bukan Koleksi Firestore)', [
    'Topik (12: T01-T12, fase A-C, prasyarat, wilayah, capaian)',
    'Lesson (24: L1 Kenalan + 36 langkah interaktif, L2 Latihan)',
    'PaketKelas (6 kelas x 2 butir pengantar)  |  Lencana (8)',
    'GeneratorSoal (48 templat, statusValidasi: PENDING_EDUCATOR_REVIEW)',
  ]);
  s += c1.svg;

  s += `</svg>`;
  return { name: '09-erd', w, h, svg: s };
}

// 10. Deployment Diagram (simple black-and-white UML)
function buildDeployment() {
  const w = 960, h = 480;
  let s = baseHeader(w, h, 'Deployment Diagram Aplikasi Numi');

  const node3d = (x, y, bw, bh, title) => `
    <polygon points="${x},${y} ${x + 12},${y - 12} ${x + bw + 12},${y - 12} ${x + bw},${y}" class="box"/>
    <polygon points="${x + bw},${y} ${x + bw + 12},${y - 12} ${x + bw + 12},${y + bh - 12} ${x + bw},${y + bh}" class="box"/>
    <rect x="${x}" y="${y}" width="${bw}" height="${bh}" class="box"/>
    <text x="${x + bw / 2}" y="${y + 22}" text-anchor="middle" class="h2">${esc(title)}</text>
  `;

  // Left: Android Device
  s += node3d(38, 86, 420, 330, '<<device>> Perangkat Android (API 26+)');
  s += rectBox(62, 126, 372, 118, [
    '<<artifact>> numi-release.apk (Flutter 3.47.5)',
    'UI 12 Pulau, Mesin Diagnostik, Mastery, Audio SoLoud+TTS',
    'Katalog 12 Topik, 24 Lesson, 48 Templat Soal',
    'Firebase Auth, Google Sign-In & Firestore SDK',
  ], { boldFirst: true });
  s += rectBox(62, 266, 178, 124, [
    '<<database>> Sembast',
    'DB lokal per UID wali:',
    'wali, sinkron-profil,',
    'cadangan-konflik,',
    'preferensi-petualangan',
  ], { boldFirst: true });
  s += rectBox(256, 266, 178, 124, [
    '<<storage>>',
    'SharedPreferences',
    'Izin sinkron cloud,',
    '7 pengaturan audio',
    'perangkat',
  ], { boldFirst: true });
  s += `<line x1="150" y1="244" x2="150" y2="266" class="line" marker-end="url(#arrow)"/>`;
  s += `<line x1="345" y1="244" x2="345" y2="266" class="line" marker-end="url(#arrow)"/>`;

  // Right top: Google Cloud / Firebase
  s += node3d(545, 86, 365, 200, '<<cloud>> Google Cloud / Firebase (numi-imun)');
  s += rectBox(568, 124, 320, 56, [
    'Firebase Authentication + Google OAuth',
    'Verifikasi identitas wali & sesi UID',
  ], { boldFirst: true });
  s += rectBox(568, 198, 320, 72, [
    'Cloud Firestore (asia-southeast2)',
    'wali/{uid}/profil/{profilId}',
    'firestore.rules & firestore.indexes.json',
  ], { boldFirst: true });

  // Right bottom: GitHub Releases
  s += node3d(545, 326, 365, 90, '<<distribution>> GitHub Releases');
  s += rectBox(568, 360, 320, 42, ['Repositori h4yleyL33/numi (APK & SHA-256)']);

  // Connections
  s += `<line x1="458" y1="152" x2="545" y2="152" class="line" marker-end="url(#arrow)"/>`;
  s += `<text x="502" y="144" text-anchor="middle" class="small">HTTPS</text>`;
  s += `<line x1="458" y1="234" x2="545" y2="234" class="line-dash" marker-end="url(#arrow)"/>`;
  s += `<text x="502" y="226" text-anchor="middle" class="small">Opsional 30d</text>`;
  s += `<line x1="545" y1="378" x2="458" y2="378" class="line-dash" marker-end="url(#open-arrow)"/>`;
  s += `<text x="502" y="370" text-anchor="middle" class="small">Unduh APK</text>`;

  s += `<text x="38" y="452" class="small">Catatan: Tidak ada server backend/VPS/Cloud Functions. Seluruh proses belajar dan penilaian berjalan offline-first di perangkat.</text>`;
  s += `</svg>`;
  return { name: '10-deployment', w, h, svg: s };
}

// 11. Alur Rilis
function buildAlurRilis() {
  const w = 960, h = 250;
  let s = baseHeader(w, h, 'Alur Build, Verifikasi, dan Rilis Aplikasi Numi');
  const steps = [
    ['1. Pengembangan', 'Kode Flutter &', 'Aturan Firestore'],
    ['2. Gerbang Uji', 'analyze, 194+ tes,', 'probe OS, rules'],
    ['3. Build Artefak', 'APK Release,', 'Web & SHA-256'],
    ['4. Distribusi', 'GitHub Releases', '(Ring 0 / QA)'],
    ['5. Evaluasi', 'Validasi Guru &', 'Pilot Ring 1'],
  ];
  steps.forEach((st, i) => {
    const x = 28 + i * 186;
    s += rectBox(x, 84, 158, 76, st, { rx: 8, boldFirst: true });
    if (i < steps.length - 1) {
      s += `<line x1="${x + 158}" y1="122" x2="${x + 186}" y2="122" class="line" marker-end="url(#arrow)"/>`;
    }
  });
  s += `<path d="M 304 160 L 304 196 L 107 196 L 107 160" class="line-dash" marker-end="url(#arrow)"/>`;
  s += `<text x="206" y="212" text-anchor="middle" class="small">[Gagal -> Perbaiki]</text>`;
  s += `<path d="M 851 160 L 851 196 L 479 196 L 479 160" class="line-dash" marker-end="url(#arrow)"/>`;
  s += `<text x="665" y="212" text-anchor="middle" class="small">[Temuan -> Rilis Korektif versionCode+1]</text>`;
  s += `</svg>`;
  return { name: '11-alur-rilis', w, h, svg: s };
}

const diagrams = [
  buildUseCase(),
  buildActivity(),
  seqDiag(),
  seqLearn(),
  seqAuth(),
  buildNavHierarki(),
  buildNavAlur(),
  buildPackages(),
  buildErd(),
  buildDeployment(),
  buildAlurRilis(),
];

for (const d of diagrams) {
  const svgPath = path.join(svgDir, `${d.name}.svg`);
  const pngPath = path.join(pngDir, `${d.name}.png`);
  const htmlPath = path.join(outDir, `${d.name}.tmp.html`);
  fs.writeFileSync(svgPath, d.svg, 'utf8');
  const html = `<!doctype html><html><body style="margin:0;padding:0;background:#fff;overflow:hidden">${d.svg}</body></html>`;
  fs.writeFileSync(htmlPath, html, 'utf8');
  const fileUrl = 'file:///' + htmlPath.replace(/\\/g, '/');
  execFileSync(
    CHROME,
    [
      '--headless=new',
      '--disable-gpu',
      '--hide-scrollbars',
      '--force-device-scale-factor=2',
      `--window-size=${d.w},${d.h}`,
      `--screenshot=${pngPath}`,
      fileUrl,
    ],
    { stdio: 'pipe' },
  );
  fs.unlinkSync(htmlPath);
  console.log(`Rendered ${d.name}.png (${d.w}x${d.h} @2x)`);
}
