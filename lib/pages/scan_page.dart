import 'package:cater_app/pages/home_pages.dart';
import 'package:cater_app/pages/result_page.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  MobileScannerController cameraController = MobileScannerController();
  bool isTorchOn = false;

  void _onDetect(BarcodeCapture barcodeCapture) {
    final List<Barcode> barcodes = barcodeCapture.barcodes;
    if (barcodes.isNotEmpty) {
      final String code = barcodes.first.rawValue ?? "No data";
      cameraController.stop();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultPage(result: code),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.indigo,
        toolbarHeight: 0,
      ),
      body: SafeArea(
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(0),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  color: Colors.indigo,
                  child: Row(
                    children: [
                      IconButton(onPressed: (){
                        Navigator.pushReplacement(
                          context, 
                          MaterialPageRoute(builder: (context) => const HomePages()));
                      }, 
                      icon: Icon(Icons.arrow_back, color: Colors.white, size: 50,)),
                      SizedBox(width: MediaQuery.of(context).size.width * 0.05),
                      Align(
                        alignment: Alignment.center,
                        child: Text(
                          'Scan Barcode',
                          style: GoogleFonts.poppins(textStyle: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      ),
                    ],
                  )
                )
              ),
              Expanded(
                flex: 6,
                child: Stack (
                  children: [
                    MobileScanner(
                      controller: cameraController,
                      onDetect: _onDetect,
                    ),
                  ],
                )
              ),
              Expanded(
                child: Container(
                  color: Colors.indigo,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: (){
                          cameraController.toggleTorch();
                          setState(() {
                            isTorchOn = !isTorchOn;
                          });
                      }, 
                        child: Icon(isTorchOn ? Icons.flashlight_on : Icons.flashlight_off
                        , size: 30,)
                      ),
                      SizedBox(width: 50,),
                      ElevatedButton(
                        onPressed: () {
                          cameraController.switchCamera();
                      }, 
                        child: Icon(Icons.flip_camera_android, size: 30,)
                      )
                    ],
                  ),
                )
              )
            ]
          ),
        )
      ),
    );
  }
}