// Salin sebagai api_config.dart hanya jika berkas lokal itu belum ada.
// Kunci yang dimasukkan langsung ke Flutter web dapat dibaca pengunjung.
// Gunakan backend/proxy untuk menyimpan kunci rahasia pada deployment publik.
class ApiConfig {
  static const List<String> geminiApiKeys = <String>[];
}
