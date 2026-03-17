import 'dart:convert';
import 'package:cater_app/pages/login_page.dart';
import 'package:cater_app/pages/scan_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cater_app/services/get_api_pelanggan.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class HomePages extends StatefulWidget {
  const HomePages({super.key});

  @override
  State<HomePages> createState() => _HomePagesState();
}

class _HomePagesState extends State<HomePages> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> pelangganList=[];
  List<dynamic> initialPelangganList = [];
  bool isLoading = false;
  int displayedCount = 5;

  void initState() {
    super.initState();
    _fetchInitialPelanggan();
  }

  void _fetchInitialPelanggan() async {
    List<dynamic> hasil = await searchPelanggan("");
    setState(() {
      pelangganList = hasil;
      initialPelangganList = hasil;
    });
  }

  void _logout() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  Navigator.pushReplacement(
    context,
    MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Konfirmasi Logout", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: Text("Apakah Anda yakin ingin logout?", style: GoogleFonts.poppins()),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text("Batal", style: GoogleFonts.poppins(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _logout();
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
              child: Text("Ya, Logout", style: GoogleFonts.poppins(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _searchPelanggan() async {
    String query = _searchController.text;
    if (query.isEmpty) {
      setState(() {
        pelangganList = initialPelangganList;
        displayedCount = 6;
      });
    } else {
      List<dynamic> hasil = await searchPelanggan(query);
      setState(() {
        pelangganList = hasil;
        displayedCount = 6;
      });
    }
  }

  void _loadMore() {
    setState(() {
      displayedCount += 10;
    });
  }

  Future<void> updateMeteran(String idPelanggan, String namaPelanggan, String nilaiMeteran, XFile? image, String? imagePath) async {
    final String apiUrl = "http://160.19.18.171/etoya/inc/hasil_catatm.php";

    setState(() {
      isLoading = true;
    });

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? userId = prefs.getString('username');

      // 1. Buat Multipart Request
      var request = http.MultipartRequest('POST', Uri.parse(apiUrl));

      // 2. Tambahkan semua field teks
      request.fields['idpelanggan'] = idPelanggan;
      request.fields['namapelanggan'] = namaPelanggan;
      request.fields['standakhir'] = nilaiMeteran;
      request.fields['kodecatat'] = ''; // Sesuai kode lama Anda
      request.fields['userid'] = userId ?? '';
      
      // Ini tidak diperlukan karena nama file akan dikirim oleh MultipartFile
      // request.fields['imagePath'] = imagePath ?? ''; 

      // 3. Tambahkan file gambar jika ada
      if (image != null) {
        // 'foto' adalah nama field yang diharapkan oleh skrip PHP Anda (dari $_FILES['foto'])
        request.files.add(await http.MultipartFile.fromPath(
          'foto', 
          image.path
        ));
      }

      // 4. Kirim request dan tunggu response
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      print("Response status: ${response.statusCode}");
      print("Response body: ${response.body}");

      if (response.statusCode == 200) {
        var jsonResponse = json.decode(response.body);
        Navigator.pop(context); // Pop dialog konfirmasi
        
        // Anda mungkin ingin pop modal bottom sheet juga jika masih terbuka
        // Navigator.pop(context); 

        if (jsonResponse["success"] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(jsonResponse["message"], style: GoogleFonts.poppins()),
              backgroundColor: Colors.green,
            ),
          );
          _fetchInitialPelanggan(); // Muat ulang data setelah berhasil
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(jsonResponse["message"], style: GoogleFonts.poppins()),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        // Handle server error
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error dari server: ${response.statusCode}", style: GoogleFonts.poppins())),
        );
      }
    } catch (e) {
      print("Terjadi exception: $e"); // Cetak error sebenarnya untuk debugging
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

  void _showUpdateModal(BuildContext context, dynamic pelanggan) {
    TextEditingController meteranController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Update Meteran",
                style: GoogleFonts.poppins(
                  fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                "Pelanggan: ${pelanggan["namapelanggan"]}",
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.indigo),
              ),
              const SizedBox(height: 5),
              Text(
                "${pelanggan["alamat"]}",
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.indigo),
              ),
              SizedBox(height: 20),
              TextField(
                controller: meteranController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Nilai Meteran",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                ),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  String nilaiMeteran = meteranController.text;
                  if (nilaiMeteran.isNotEmpty) {
                    _showcamera(pelanggan["nopelanggan"], pelanggan["namapelanggan"], nilaiMeteran);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                ),
                child: Text(
                  "Update",
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showcamera(String idPelanggan,String namaPelanggan, String nilaiMeteran) async {
    final ImagePicker _picker = ImagePicker();
    final XFile? image = await _picker.pickImage(source: ImageSource.camera, 
    maxWidth: 1024,
    maxHeight: 1024,
    imageQuality: 80,);
    final String? imagePath = image?.path;
    _showConfirmationDialog(context, idPelanggan, namaPelanggan, nilaiMeteran, image, imagePath);
  }

  void _showConfirmationDialog(BuildContext context, String idPelanggan, String namaPelanggan, String nilaiMeteran, XFile? image, String? imagePath) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Konfirmasi", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
          content: Text("Apakah Anda yakin sudah memasukkan nilai meteran dengan benar?", style: GoogleFonts.poppins()),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text("Batal", style: GoogleFonts.poppins(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await updateMeteran(idPelanggan, namaPelanggan, nilaiMeteran, image, imagePath);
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
        automaticallyImplyLeading: false,
        title: Text('PAB Cater', style: GoogleFonts.poppins(textStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 25)),),
        backgroundColor: Colors.indigo,
        actions: [
          IconButton(
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout, color: Colors.white, size: 30))
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Cari Nama Pelanggan',
                style: GoogleFonts.poppins(textStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,)),
              ),
            )
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: Icon(Icons.qr_code_scanner, color: Colors.indigo),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ScanPage()),
                    );
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.0),
                  borderSide: const BorderSide(color: Colors.indigo),
                ),
              ),
            ),
          ),
          Padding(
            padding:  EdgeInsets.all(8.0),
            child: ElevatedButton(
              onPressed: _searchPelanggan,
              style: ButtonStyle(backgroundColor: WidgetStatePropertyAll<Color>(Colors.indigo)),
              child: Text('Cari',
                style: GoogleFonts.poppins(color: Colors.white),
                ),
              ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: (displayedCount < pelangganList.length)
                  ? displayedCount
                  : pelangganList.length,
              itemBuilder: (context, index) {
                var pelanggan = pelangganList[index];
                return ListTile(
                  title: Text(
                    pelanggan["namapelanggan"],
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    pelanggan["alamat"],
                    style: GoogleFonts.poppins(),
                  ),
                  leading: CircleAvatar(
                    child: Text(pelanggan["namapelanggan"][0]),
                  ),
                  onTap: () => _showUpdateModal(context, pelanggan),
                );
              },
            ),
          ),
          if (displayedCount < pelangganList.length)
            Padding(
              padding: const EdgeInsets.only(bottom: 40.0),
              child: ElevatedButton(
                onPressed: _loadMore,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
                child: Text(
                  'Tampilkan Lebih Banyak',
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}