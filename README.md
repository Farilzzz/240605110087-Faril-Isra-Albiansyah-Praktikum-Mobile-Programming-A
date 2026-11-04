# 240605110087 — Faril Isra Albiansyah — Praktikum Mobile Programming A

Nama: Faril Isra Albiansyah
NIM: 240605110087
Kelas: Mobile Programming Practikum A

Repository pengumpulan lokal berisi **22 proyek Flutter** dari Modul 1–13 dan satu proyek UTS.

## Struktur

- `Modul 01` sampai `Modul 13`: tiap modul berisi `Project/<nama_project>/` dan satu PDF laporan.
- `UTS/gym_app/`: aplikasi GET FIT GYM.
- `UTS/Laporan UTS.pdf`: laporan UTS yang telah diaudit terhadap source.

## Daftar proyek

| Bagian | Proyek | Laporan |
|---|---|---|
| Modul 01 | [`pengujian`](Modul%2001/Project/pengujian/) | [PDF](Modul%2001/Laporan%20Praktikum%20Modul%201.pdf) |
| Modul 02 | [`row_and_column`](Modul%2002/Project/row_and_column/) | [PDF](Modul%2002/Laporan%20Praktikum%20Modul%202.pdf) |
| Modul 03 | [`alignment`](Modul%2003/Project/alignment/) | [PDF](Modul%2003/Laporan%20Praktikum%20Modul%203.pdf) |
| Modul 04 | [`demo_flexible`](Modul%2004/Project/demo_flexible/) | [PDF](Modul%2004/Laporan%20Praktikum%20Modul%204.pdf) |
| Modul 05 | [`demo_card`](Modul%2005/Project/demo_card/) | [PDF](Modul%2005/Laporan%20Praktikum%20Modul%205.pdf) |
| Modul 05 | [`demo_sizedbox`](Modul%2005/Project/demo_sizedbox/) | [PDF](Modul%2005/Laporan%20Praktikum%20Modul%205.pdf) |
| Modul 05 | [`music_card`](Modul%2005/Project/music_card/) | [PDF](Modul%2005/Laporan%20Praktikum%20Modul%205.pdf) |
| Modul 06 | [`demo_gridview`](Modul%2006/Project/demo_gridview/) | [PDF](Modul%2006/Laporan%20Praktikum%20Modul%206.pdf) |
| Modul 06 | [`demo_gridview_builder`](Modul%2006/Project/demo_gridview_builder/) | [PDF](Modul%2006/Laporan%20Praktikum%20Modul%206.pdf) |
| Modul 06 | [`demo_listview`](Modul%2006/Project/demo_listview/) | [PDF](Modul%2006/Laporan%20Praktikum%20Modul%206.pdf) |
| Modul 07 | [`demo_navigasi`](Modul%2007/Project/demo_navigasi/) | [PDF](Modul%2007/Laporan%20Praktikum%20Modul%207.pdf) |
| Modul 07 | [`demo_navigasi_pageroute`](Modul%2007/Project/demo_navigasi_pageroute/) | [PDF](Modul%2007/Laporan%20Praktikum%20Modul%207.pdf) |
| Modul 07 | [`tugas_navigasi`](Modul%2007/Project/tugas_navigasi/) | [PDF](Modul%2007/Laporan%20Praktikum%20Modul%207.pdf) |
| Modul 08 | [`demo_navigasi_namedroute`](Modul%2008/Project/demo_navigasi_namedroute/) | [PDF](Modul%2008/Laporan%20Praktikum%20Modul%208.pdf) |
| Modul 08 | [`navigasi_argumen`](Modul%2008/Project/navigasi_argumen/) | [PDF](Modul%2008/Laporan%20Praktikum%20Modul%208.pdf) |
| Modul 09 | [`counter_app`](Modul%2009/Project/counter_app/) | [PDF](Modul%2009/Laporan%20Praktikum%20Modul%209.pdf) |
| Modul 09 | [`like_button_app`](Modul%2009/Project/like_button_app/) | [PDF](Modul%2009/Laporan%20Praktikum%20Modul%209.pdf) |
| Modul 09 | [`tasbih_app`](Modul%2009/Project/tasbih_app/) | [PDF](Modul%2009/Laporan%20Praktikum%20Modul%209.pdf) |
| Modul 10 | [`game_app`](Modul%2010/Project/game_app/) | [PDF](Modul%2010/Laporan%20Praktikum%20Modul%2010.pdf) |
| Modul 11 | [`tasbih_getx`](Modul%2011/Project/tasbih_getx/) | [PDF](Modul%2011/Laporan%20Praktikum%20Modul%2011.pdf) |
| Modul 12 | [`lokasi_flutter`](Modul%2012/Project/lokasi_flutter/) | [PDF](Modul%2012/Laporan%20Praktikum%20Modul%2012.pdf) |
| Modul 13 | [`flutter_crud_api`](Modul%2013/Project/flutter_crud_api/) | [PDF](Modul%2013/Laporan%20Praktikum%20Modul%2013.pdf) |
| UTS | [`gym_app`](UTS/gym_app/) | [PDF](UTS/Laporan%20UTS.pdf) |

## Penjelasan Modul 12 dan Modul 13

### Modul 12 — Lokasi dan Geocoding (`lokasi_flutter`)
- **Deskripsi:** Aplikasi Flutter untuk mengambil posisi koordinat GPS pengguna secara akurat menggunakan package `geolocator` dan melakukan reverse geocoding ke nama wilayah/alamat (kelurahan/kecamatan dan kota) menggunakan package `geocoding`.
- **Fitur Utama:** Pengecekan status layanan lokasi (GPS), penanganan izin runtime (`LocationPermission`), pengambilan koordinat dengan batas waktu (*timeout* 15 detik), serta reverse geocoding bertingkat (*retry mechanism*).
- **Struktur:** `Modul 12/Project/lokasi_flutter/` dan `Modul 12/Laporan Praktikum Modul 12.pdf`.

### Modul 13 — CRUD REST API Client-Server (`flutter_crud_api`)
- **Deskripsi:** Aplikasi Flutter operasi CRUD (*Create, Read, Update, Delete*) lengkap berkomunikasi dengan REST API publik JSONPlaceholder (`https://jsonplaceholder.typicode.com/posts`).
- **Fitur Utama:** Operasi HTTP GET, POST, PUT, dan DELETE menggunakan package `http`, pemodelan data `Post.fromJson`, konfirmasi dialog hapus, modal dialog tambah/edit data, serta penanganan error jaringan.
- **Struktur:** `Modul 13/Project/flutter_crud_api/` dan `Modul 13/Laporan Praktikum Modul 13.pdf`.

## Cara umum menjalankan proyek

Masuk ke folder proyek, lalu jalankan `flutter pub get`, `flutter devices`, dan `flutter run -t lib/main.dart`. Detail package, fitur, batasan, dan tautan laporan tersedia pada README tiap proyek.
