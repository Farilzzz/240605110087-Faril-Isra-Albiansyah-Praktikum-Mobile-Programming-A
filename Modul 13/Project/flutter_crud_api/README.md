# flutter_crud_api

Aplikasi Flutter Operasi CRUD (Create, Read, Update, Delete) menggunakan REST API publik JSONPlaceholder.

## Fitur Utama
- **Create Post**: Mengirim permintaan HTTP `POST` ke `/posts` dengan payload JSON.
- **Read Post**: Mengirim permintaan HTTP `GET` ke `/posts/1` untuk memuat data contoh.
- **Update Post**: Mengirim permintaan HTTP `PUT` ke `/posts/1` dengan modal dialog edit yang terisi data lama secara otomatis (*prefilled*).
- **Delete Post**: Mengirim permintaan HTTP `DELETE` ke `/posts/1` dengan konfirmasi *AlertDialog*.
- **State Management**: Menggunakan `StatefulWidget` dengan variabel state `createdPost` dan `setState()`.
- **Desain & Responsivitas**: Dilengkapi perlindungan `SingleChildScrollView` dan `AlertDialog(scrollable: true)` untuk mencegah *overflow*.
- **Error Handling**: Perlindungan *asynchronous gap* (`mounted`), serta blok `try-catch` saat offline atau terjadi gangguan jaringan.

## Menjalankan Aplikasi
1. Dapatkan dependensi:
   ```bash
   flutter pub get
   ```
2. Jalankan analisis kode:
   ```bash
   flutter analyze --no-fatal-infos
   ```
3. Jalankan pengujian:
   ```bash
   flutter test
   ```
4. Build APK debug:
   ```bash
   flutter build apk --debug
   ```
5. Pasang ke emulator / perangkat:
   ```bash
   flutter run
   ```
