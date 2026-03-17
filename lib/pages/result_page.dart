import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class ResultPage extends StatefulWidget {
  final String result;

  const ResultPage({super.key, required this.result});

  @override
  _ResultPageState createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  final TextEditingController meteranController = TextEditingController();
  bool isLoading = false; // Loading untuk proses simpan data
  bool isFetchingData = true; // Loading untuk proses ambil data pelanggan
  
  String? idPelanggan;
  String? namaPelanggan;
  String? alamatPelanggan;

  @override
  void initState() {
    super.initState();
    idPelanggan = extractIDFromQR(widget.result);
    
    if (idPelanggan != null && idPelanggan!.isNotEmpty) {
      fetchPelangganData(idPelanggan!);
    } else {
      setState(() {
        isFetchingData = false;
        namaPelanggan = "ID Tidak Valid";
        alamatPelanggan = "-";
      });
    }
  }

  String? extractIDFromQR(String qrData) {
    List<String> lines = qrData.split("\n");
    for (var line in lines) {
      if (line.toUpperCase().contains("ID") || line.contains(":")) {
         List<String> parts = line.split(":");
         if(parts.length >= 2) {
            return parts[1].trim(); 
         }
      }
    }
    return qrData.trim();
  }

  Future<void> fetchPelangganData(String id) async {
    final String apiUrl = "http://160.19.18.171/etoya/inc/get_namaqr.php";

    try {
      var response = await http.post(Uri.parse(apiUrl), body: {
        'nopelanggan': id,
      });

      if (response.statusCode == 200) {
        var jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          setState(() {
            namaPelanggan = jsonResponse['data']['namapelanggan'];
            alamatPelanggan = jsonResponse['data']['alamat'];
            isFetchingData = false;
          });
        } else {
          setState(() {
            namaPelanggan = "Tidak Ditemukan";
            alamatPelanggan = jsonResponse['message'];
            isFetchingData = false;
          });
        }
      } else {
        throw Exception("Server Error");
      }
    } catch (e) {
      setState(() {
        namaPelanggan = "Error Koneksi";
        alamatPelanggan = "Gagal mengambil data";
        isFetchingData = false;
      });
      print("Error fetching data: $e");
    }
  }

  Future<void> updateMeteran(String idPelanggan, String namaPelanggan, String nilaiMeteran, XFile? image, String? imagePath) async {
    final String apiUrl = "http://160.19.18.171/etoya/inc/hasil_catatm.php";

    setState(() {
      isLoading = true;
    });

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? userId = prefs.getString('username');

      var request = http.MultipartRequest('POST', Uri.parse(apiUrl));

      request.fields['idpelanggan'] = idPelanggan;
      request.fields['namapelanggan'] = namaPelanggan;
      request.fields['standakhir'] = nilaiMeteran;
      request.fields['kodecatat'] = ''; 
      request.fields['userid'] = userId ?? '';

      if (image != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto', 
          image.path
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        var jsonResponse = json.decode(response.body);
        Navigator.pop(context); 

        if (jsonResponse["success"] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(jsonResponse["message"], style: GoogleFonts.poppins()),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(jsonResponse["message"], style: GoogleFonts.poppins()),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error dari server: ${response.statusCode}", style: GoogleFonts.poppins())),
        );
      }
    } catch (e) {
      print("Terjadi exception: $e");
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Terjadi kesalahan! Periksa koneksi internet Anda.", style: GoogleFonts.poppins())),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _showcamera(String id, String nama, String nilaiMeteran) async {
    final ImagePicker _picker = ImagePicker();
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera, 
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );
    // Cek jika user membatalkan pengambilan gambar
    if (image == null) return;
    
    final String? imagePath = image.path;
    _showConfirmationDialog(context, id, nama, nilaiMeteran, image, imagePath);
  }

  void _showConfirmationDialog(BuildContext context, String id, String nama, String nilaiMeteran, XFile? image, String? imagePath) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Konfirmasi", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("ID: $id", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              Text("Nama: $nama", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
              SizedBox(height: 10),
              Text("Apakah Anda yakin stand meteran sudah benar?", style: GoogleFonts.poppins()),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Batal", style: GoogleFonts.poppins(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await updateMeteran(id, nama, nilaiMeteran, image, imagePath);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
              child: Text("Ya, Update", style: GoogleFonts.poppins(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.indigo,
        title: Text(
          "Hasil Scan",
          style: GoogleFonts.poppins(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: isFetchingData 
            ? Center(child: CircularProgressIndicator()) // Tampilkan loading saat ambil data API
            : SingleChildScrollView( // Tambahkan scroll agar aman di layar kecil
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "ID Pelanggan:",
                      style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
                    ),
                    Text(
                      idPelanggan ?? "-",
                      style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.indigo),
                    ),
                    const SizedBox(height: 15),
                    
                    Text(
                      "Nama:",
                      style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
                    ),
                    Text(
                      namaPelanggan ?? "Tidak ditemukan",
                      style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 15),
                    
                    Text(
                      "Alamat:",
                      style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
                    ),
                    Text(
                      alamatPelanggan ?? "Tidak ditemukan",
                      style: GoogleFonts.poppins(fontSize: 16),
                    ),
                    
                    const Divider(height: 40, thickness: 1.5),
                    
                    TextField(
                      controller: meteranController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "Stand Meteran (Angka)",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        prefixIcon: Icon(Icons.speed),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: (isLoading || namaPelanggan == "Tidak Ditemukan" || namaPelanggan == "Error Koneksi")
                            ? null
                            : () async {
                                if (meteranController.text.isNotEmpty && idPelanggan != null) {
                                  _showcamera(idPelanggan!, namaPelanggan!, meteranController.text);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text("Masukkan nilai meteran!", style: GoogleFonts.poppins())),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          padding: EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                        ),
                        child: isLoading
                            ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text("Ambil Foto & Update", style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}