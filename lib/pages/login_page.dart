import 'package:cater_app/pages/home_pages.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _login() async {
  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });

  String email = _emailController.text.trim();
  String password = _passwordController.text.trim();

  if (email.isEmpty || password.isEmpty) {
    setState(() {
      _errorMessage = "Username dan password tidak boleh kosong";
      _isLoading = false;
    });
    return;
  }

  try {
    final response = await http.post(
      Uri.parse("http://160.19.18.171/etoya/inc/loginm.php"), // Sesuaikan dengan URL backend
      body: {
        'username': email,
        'password': password,
      },
    );

    if (response.statusCode == 200) {
      var jsonResponse = json.decode(response.body);
      if (jsonResponse['success']) {
        // Jika login berhasil, simpan status login di SharedPreferences
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('username', email);

        // Pindah ke halaman HomePages
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomePages()),
        );
      } else {
        setState(() {
          _errorMessage = jsonResponse['message'] ?? "Login gagal!";
        });
      }
    } else {
      setState(() {
        _errorMessage = "Server error. Coba lagi nanti!";
      });
    }
  } catch (e) {
    setState(() {
      _errorMessage = "Tidak dapat terhubung ke server!";
    });
  }

  setState(() {
    _isLoading = false;
  });
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: MediaQuery.of(context).size.width * 0.1,
        automaticallyImplyLeading: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(30),
            bottomRight: Radius.circular(30)
          )
        ),
        title: Text(
          'PAB Prima Lestari',
          style: GoogleFonts.poppins(textStyle: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 30)),
        ),
        backgroundColor: Colors.indigo,
        toolbarHeight: 200,
      ),
      body: Container(
        width:double.infinity,
        padding: EdgeInsets.all(8.0),
        child: Column(
          children: [
            SizedBox(height: 100),
            TextField(
            controller: _emailController,
            decoration: InputDecoration(
              labelText: 'Username',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
              ),
              prefixIcon: Icon(Icons.person),
            ),
            keyboardType: TextInputType.emailAddress,
          ),
          SizedBox(height: 20),
          TextField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: 'Password',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
              ),
              prefixIcon: Icon(Icons.lock),
            ),
            obscureText: true,
          ),
          SizedBox(height: 100),
          if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                ),
              ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _login,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoading
                    ? CircularProgressIndicator(color: Colors.white)
                    : Text(
                        'Login',
                        style: GoogleFonts.poppins(
                          textStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}