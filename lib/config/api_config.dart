// ============================================================
// KONFIGURASI ALAMAT API SIPUSTAKA
// ============================================================
// Developer: Ghazy Nabil Alghfari (707012400023 - D4SIKC)
// Jalankan Laravel dengan perintah:
//   php artisan serve --host=0.0.0.0 --port=8000
//
// Untuk Android Emulator gunakan 10.0.2.2.
// Untuk HP fisik di Wi-Fi yang sama, ganti dengan IPv4 laptop (cek `ipconfig`).

class ApiConfig {
  static const String ip = '10.0.2.2';
  static const String port = '8000';

  // Hasil akhirnya: http://10.0.2.2:8000/api
  static const String baseUrl = 'http://$ip:$port/api';
}
