import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'article_model.dart';

class ApiService {
  static const _apiKey = '7471976f73c64077b8cb6fcc567680b6';

  // ✅ URL Direct (untuk Mobile/Desktop)
  static const _newsUrl =
      'https://newsapi.org/v2/everything?q=tesla&sortBy=publishedAt&apiKey=$_apiKey';

  // 🔧 Alternatif Proxy yang lebih stabil untuk Web
  // Pilih salah satu yang berfungsi:

  // // Opsi 1: cors-anywhere (memerlukan demo request sekali)
  //  static const _proxyUrl =
  //     'https://cors-anywhere.herokuapp.com/https://newsapi.org/v2/everything?q=tesla&sortBy=publishedAt&apiKey=$_apiKey';

  // // Opsi 2: allorigins
  static String get _proxyUrl =>
      'https://api.allorigins.win/get?url=${Uri.encodeComponent(_newsUrl)}';

  // Opsi 3: corsproxy (backup)
  // static String get _proxyUrl =>
  //     'https://corsproxy.io/?${Uri.encodeComponent(_newsUrl)}';

  Future<List<Article>> fetchArticles() async {
    try {
      // 🌐 Jika Web → pakai proxy, jika Mobile/Desktop → direct
      final String url = kIsWeb ? _proxyUrl : _newsUrl;

      print('🔗 Fetching from: ${kIsWeb ? "Proxy" : "Direct"}');

      final response = await http
          .get(
            Uri.parse(url),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              if (!kIsWeb) 'User-Agent': 'NewsApp/1.0',
            },
          )
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('⏱️ Request timeout - Server tidak merespons');
            },
          );

      print('📊 Status Code: ${response.statusCode}');

      if (response.statusCode == 200) {
        // Parse response
        String bodyString = response.body;

        // Jika menggunakan allorigins, perlu extract dari wrapper
        if (_proxyUrl.contains('allorigins')) {
          final wrapper = jsonDecode(bodyString);
          bodyString = wrapper['contents'];
        }

        final jsonData = jsonDecode(bodyString);

        // Validasi response dari NewsAPI
        if (jsonData['status'] != 'ok') {
          throw Exception(
            'API Error: ${jsonData['message'] ?? 'Unknown error'}',
          );
        }

        if (jsonData['articles'] == null || jsonData['articles'].isEmpty) {
          throw Exception('Tidak ada artikel ditemukan');
        }

        final List<dynamic> articlesJson = jsonData['articles'];
        print('✅ Berhasil memuat ${articlesJson.length} artikel');

        return articlesJson
            .map((e) => Article.fromJson(e))
            .where(
              (article) =>
                  article.title != null && article.title != '[Removed]',
            )
            .toList();
      } else if (response.statusCode == 403) {
        throw Exception(
          '❌ Akses ditolak (403). Coba:\n'
          '1. Ganti proxy atau\n'
          '2. Jalankan di Mobile/Desktop',
        );
      } else if (response.statusCode == 429) {
        throw Exception('⚠️ Terlalu banyak request. Tunggu sebentar.');
      } else {
        throw Exception('Server error (${response.statusCode})');
      }
    } on http.ClientException catch (e) {
      throw Exception('❌ Koneksi gagal: $e\nPeriksa internet Anda');
    } on FormatException catch (e) {
      throw Exception('❌ Response tidak valid: $e');
    } catch (e) {
      throw Exception('❌ Error: $e');
    }
  }
}
