import 'dart:convert';
import 'package:http/http.dart' as http;

Future<List<dynamic>> searchPelanggan(String nama) async {
  final response = await http.get(Uri.parse("http://160.19.18.171/etoya/inc/tampil_datam.php?nama=$nama"));

  if (response.statusCode == 200) {
    return jsonDecode(response.body);
  } else {
    throw Exception("Gagal mengambil data");
  }
}