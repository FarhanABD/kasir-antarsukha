import 'dart:io';
import 'package:flutter/material.dart';
import 'kasir_barber_page.dart';
import 'kasir_angkringan_page.dart';
import '../services/thermal_printer_service.dart';
import 'package:permission_handler/permission_handler.dart';

class DashboardPage extends StatefulWidget {
  final String initialMode;

  const DashboardPage({super.key, required this.initialMode});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late bool isAngkringanMode;

  @override
  void initState() {
    super.initState();
    isAngkringanMode = widget.initialMode == "POS Angkringan";
    _initPrinterSafe();
  }

  /// ================= INIT PRINTER =================
  Future<void> _initPrinterSafe() async {
    await Future.delayed(const Duration(seconds: 1)); // 🔥 penting

    final granted = await _requestBluetoothPermission();
    if (!granted) {
      debugPrint("❌ Bluetooth permission not granted");
      return;
    }

    await ThermalPrinterService.autoConnect();
  }

  /// ================= BLUETOOTH PERMISSION =================
  Future<bool> _requestBluetoothPermission() async {
    if (!Platform.isAndroid) return true;

    // Android 12+
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();

    // Wajib untuk scan Bluetooth
    await Permission.locationWhenInUse.request();

    return await Permission.bluetoothConnect.isGranted;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: isAngkringanMode ? Colors.orange : Colors.blueGrey,
        leading: const BackButton(),
        title: Row(
          children: [
            Icon(isAngkringanMode ? Icons.store : Icons.content_cut, size: 22),
            const SizedBox(width: 8),
            Text(isAngkringanMode ? 'Kasir Angkringan' : 'Kasir Barber'),
          ],
        ),
        actions: [
          Row(
            children: [
              const Icon(Icons.content_cut, size: 18),
              Switch(
                value: isAngkringanMode,
                activeColor: Colors.white,
                onChanged: (val) {
                  setState(() {
                    isAngkringanMode = val;
                  });
                },
              ),
              const Icon(Icons.store, size: 18),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),

      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: isAngkringanMode
            ? const KasirAngkringanPage(key: ValueKey('angkringan'))
            : const KasirBarberPage(key: ValueKey('barber')),
      ),
    );
  }
}
