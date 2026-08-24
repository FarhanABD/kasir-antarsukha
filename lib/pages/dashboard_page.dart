import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'kasir_barber_page.dart';
import 'kasir_angkringan_page.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/printer_service.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'laporan_barber_page.dart';
import 'laporan_angkringan_page.dart';
import 'angkringan_expense_page.dart';

class DashboardPage extends StatefulWidget {
  final String initialMode;
  final VoidCallback onToggleTheme;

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
  StreamSubscription<bool>? _printerConnectionSub;

  @override
  void initState() {
    super.initState();
    isAngkringanMode = widget.initialMode == "POS Angkringan";
    _init();

    // Listen for printer connection state changes to rebuild UI
    _printerConnectionSub = PrinterService.connectionStream.listen((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _printerConnectionSub?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    if (Platform.isAndroid) {
      await Permission.bluetoothScan.request();
      await Permission.bluetoothConnect.request();
      await Permission.locationWhenInUse.request();
    }
  }

  /// ================= REQUEST PERMISSIONS =================
  Future<bool> _checkAndRequestPermissions() async {
    if (Platform.isAndroid) {
      Map<Permission, PermissionStatus> statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();

      // On Android 12+ (API 31+), bluetoothScan & bluetoothConnect are required.
      // On older Android, location permission is required.
      bool scanGranted = statuses[Permission.bluetoothScan]?.isGranted ?? true;
      bool connectGranted = statuses[Permission.bluetoothConnect]?.isGranted ?? true;
      bool locationGranted = statuses[Permission.locationWhenInUse]?.isGranted ??
          statuses[Permission.location]?.isGranted ??
          true;

      if (!scanGranted && !connectGranted && !locationGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Izin Bluetooth dan Lokasi dibutuhkan untuk scan printer."),
              backgroundColor: Colors.red,
            ),
          );
        }
        return false;
      }
    }
    return true;
  }

  /// ================= SCAN PRINTER =================
  void _scanPrinter() async {
    bool hasPermission = await _checkAndRequestPermissions();
    if (!hasPermission) return;

    try {
      final state = await FlutterBluePlus.adapterState.first;
      if (state != BluetoothAdapterState.on) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Mohon aktifkan Bluetooth terlebih dahulu."),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }
    } catch (_) {}

    // Fetch system paired BLE devices
    List<BluetoothDevice> systemDevices = await PrinterService.getSystemDevices();

    await PrinterService.startScan();

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Listen to scanning status updates inside modal
            StreamSubscription<bool>? scanSub;
            scanSub = PrinterService.isScanning.listen((scanning) {
              if (modalContext.mounted) {
                setModalState(() {});
              }
            });

            return PopScope(
              onPopInvokedWithResult: (didPop, result) {
                scanSub?.cancel();
              },
              child: Container(
                height: MediaQuery.of(context).size.height * 0.65,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Pilih Bluetooth Printer",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh),
                          onPressed: () async {
                            systemDevices = await PrinterService.getSystemDevices();
                            await PrinterService.startScan();
                            setModalState(() {});
                          },
                        ),
                      ],
                    ),
                    const Divider(),

                    // System Paired Devices Section if available
                    if (systemDevices.isNotEmpty) ...[
                      const Text(
                        "Perangkat Terpasang (System Paired):",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...systemDevices.map((device) {
                        final displayName = device.platformName.isNotEmpty
                            ? device.platformName
                            : (device.advName.isNotEmpty
                                ? device.advName
                                : "Bluetooth Device (${device.remoteId.str})");

                        return Card(
                          margin: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            leading: const Icon(Icons.print, color: Colors.blue),
                            title: Text(displayName),
                            subtitle: Text(device.remoteId.str),
                            onTap: () async {
                              await scanSub?.cancel();
                              Navigator.pop(modalContext);
                              _connectToDevice(device, displayName);
                            },
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      const Divider(),
                    ],

                    const Text(
                      "Hasil Scan Sekitar (BLE):",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 6),

                    Expanded(
                      child: StreamBuilder<List<ScanResult>>(
                        stream: PrinterService.scan(),
                        builder: (context, snapshot) {
                          final results = snapshot.data ?? [];
                          final isScanningNow = FlutterBluePlus.isScanningNow;

                          if (results.isEmpty) {
                            if (isScanningNow) {
                              return const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CircularProgressIndicator(),
                                    SizedBox(height: 12),
                                    Text("Mencari Bluetooth Printer..."),
                                  ],
                                ),
                              );
                            } else {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.bluetooth_searching,
                                        size: 48,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(height: 12),
                                      const Text(
                                        "Tidak ada printer terdeteksi",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        "• Pastikan Bluetooth & Lokasi (GPS) Aktif.\n"
                                        "• Pastikan Printer dinyalakan.\n"
                                        "• Jika printer menggunakan Bluetooth Classic, lakukan pairing di Pengaturan Bluetooth HP terlebih dahulu.",
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton.icon(
                                        icon: const Icon(Icons.refresh),
                                        label: const Text("Scan Ulang"),
                                        onPressed: () async {
                                          await PrinterService.startScan();
                                          setModalState(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                          }

                          return ListView.builder(
                            itemCount: results.length,
                            itemBuilder: (_, i) {
                              final device = results[i].device;
                              final displayName = device.platformName.isNotEmpty
                                  ? device.platformName
                                  : (device.advName.isNotEmpty
                                      ? device.advName
                                      : "Unknown Device (${device.remoteId.str})");

                              return ListTile(
                                leading: const Icon(Icons.print),
                                title: Text(displayName),
                                subtitle: Text(device.remoteId.str),
                                onTap: () async {
                                  await scanSub?.cancel();
                                  Navigator.pop(modalContext);
                                  _connectToDevice(device, displayName);
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// ================= CONNECT HELPER =================
  Future<void> _connectToDevice(BluetoothDevice device, String name) async {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Menghubungkan ke $name..."),
        duration: const Duration(seconds: 2),
      ),
    );

    try {
      await PrinterService.connect(device);

      if (!mounted) return;
      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Berhasil terhubung ke $name"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Gagal terhubung: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// ================= TEST PRINT =================
  Future<void> _testPrint() async {
    try {
      await PrinterService.testPrint();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("🖨 Test print berhasil"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
      );
    }
  }

  /// ================= DISCONNECT =================
  Future<void> _disconnectPrinter() async {
    await PrinterService.disconnect();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Printer diputuskan"),
        backgroundColor: Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isConnected = PrinterService.isConnected;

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
          if (isConnected)
            IconButton(
              icon: const Icon(Icons.print),
              tooltip: "Test Print",
              onPressed: _testPrint,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// ================== STATUS PRINTER CARD ==================
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isConnected
                                ? Colors.green.shade50
                                : Colors.orange.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isConnected ? Icons.print : Icons.print_disabled,
                            color: isConnected ? Colors.green : Colors.orange,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    isConnected
                                        ? "Printer Terhubung"
                                        : "Printer Belum Terhubung",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: isConnected
                                          ? Colors.green
                                          : Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isConnected
                                    ? PrinterService.connectedDeviceName
                                    : "Sambungkan printer bluetooth untuk cetak struk",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (isConnected) ...[
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.print, size: 18),
                              label: const Text("Test Print"),
                              onPressed: _testPrint,
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                            icon: const Icon(Icons.power_settings_new, size: 18),
                            label: const Text("Putuskan"),
                            onPressed: _disconnectPrinter,
                          ),
                        ] else ...[
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.bluetooth_searching),
                              label: const Text("Scan & Hubungkan Printer"),
                              onPressed: _scanPrinter,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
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

                /// PENGELUARAN ANGKRINGAN
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AngkringanExpensePage(),
                      ),
                    );
                  },
                  child: Card(
                    color: Colors.amber.shade100,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.payment, size: 40),
                          SizedBox(height: 10),
                          Text(
                            "Pengeluaran Angkringan",
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
