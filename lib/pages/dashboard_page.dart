import 'dart:io';
import 'package:flutter/material.dart';
import 'kasir_barber_page.dart';
import 'kasir_angkringan_page.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/printer_service.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'laporan_barber_page.dart';
import 'laporan_angkringan_page.dart';

class DashboardPage extends StatefulWidget {
  final String initialMode;
  final VoidCallback onToggleTheme; // 🔥 tambahkan ini

  const DashboardPage({
    super.key,
    required this.initialMode,
    required this.onToggleTheme,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late bool isAngkringanMode;
  List<ScanResult> printers = [];

  @override
  void initState() {
    super.initState();
    isAngkringanMode = widget.initialMode == "POS Angkringan";
    _init();
  }

  Future<void> _init() async {
    if (Platform.isAndroid) {
      await Permission.bluetoothScan.request();
      await Permission.bluetoothConnect.request();
      await Permission.locationWhenInUse.request();
    }
  }

  /// ================= SCAN PRINTER =================
  void _scanPrinter() async {
    await PrinterService.startScan();

    showModalBottomSheet(
      context: context,
      builder: (_) {
        return StreamBuilder<List<ScanResult>>(
          stream: PrinterService.scan(),
          builder: (context, snapshot) {
            final data = snapshot.data ?? [];

            if (data.isEmpty) {
              return const Center(child: Text("Scanning..."));
            }

            return ListView.builder(
              itemCount: data.length,
              itemBuilder: (_, i) {
                final device = data[i].device;

                return ListTile(
                  title: Text(device.name.isNotEmpty ? device.name : "Unknown"),
                  subtitle: Text(device.remoteId.str),
                  onTap: () async {
                    await PrinterService.connect(device);
                    Navigator.pop(context);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Terhubung ke ${device.name}")),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  /// ================= TEST PRINT =================
  Future<void> _testPrint() async {
    try {
      await PrinterService.testPrint();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("🖨 Test print berhasil"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: isAngkringanMode ? Colors.orange : Colors.blueGrey,
        title: const Text("Dashboard"),
        actions: [
          IconButton(
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            onPressed: widget.onToggleTheme,
          ),
          IconButton(icon: const Icon(Icons.print), onPressed: _testPrint),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ================== SCAN PRINTER ==================
            Card(
              child: ListTile(
                leading: const Icon(Icons.bluetooth),
                title: const Text("Scan Printer"),
                onTap: _scanPrinter,
              ),
            ),

            const SizedBox(height: 20),

            /// ================== MENU POS ==================
            const Text(
              "Pilih Mode POS",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                /// POS ANGKRINGAN
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const KasirAngkringanPage(),
                      ),
                    );
                  },
                  child: Card(
                    color: Colors.orange.shade100,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.restaurant, size: 40),
                          SizedBox(height: 10),
                          Text(
                            "POS Angkringan",
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                /// POS BARBER
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const KasirBarberPage(),
                      ),
                    );
                  },
                  child: Card(
                    color: Colors.blueGrey.shade100,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.content_cut, size: 40),
                          SizedBox(height: 10),
                          Text(
                            "POS Barber",
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                /// LAPORAN BARBER
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LaporanBarberPage(),
                      ),
                    );
                  },
                  child: Card(
                    color: Colors.green.shade100,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bar_chart, size: 40),
                          SizedBox(height: 10),
                          Text(
                            "Laporan Barber",
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                /// LAPORAN ANGKRINGAN
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LaporanAngkringanPage(),
                      ),
                    );
                  },
                  child: Card(
                    color: Colors.purple.shade100,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long, size: 40),
                          SizedBox(height: 10),
                          Text(
                            "Laporan Angkringan",
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            /// ================== LIST PRINTER ==================
            if (printers.isNotEmpty) ...[
              const Divider(),
              const SizedBox(height: 10),
              const Text(
                "Daftar Printer",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: printers.length,
                itemBuilder: (context, index) {
                  final device = printers[index].device;

                  return Card(
                    child: ListTile(
                      title: Text(
                        device.name.isNotEmpty ? device.name : "Unknown Device",
                      ),
                      subtitle: Text(device.remoteId.str),
                      onTap: () async {
                        await PrinterService.connect(device);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Terhubung ke ${device.name}"),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
