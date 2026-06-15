import 'dart:async';
import 'dart:math';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:esc_pos_utils/esc_pos_utils.dart';
import 'package:intl/intl.dart';

class PrinterService {
  static BluetoothDevice? selectedDevice;
  static BluetoothCharacteristic? targetCharacteristic;

  /// ================= SCAN =================
  static Stream<List<ScanResult>> scan() {
    return FlutterBluePlus.scanResults;
  }

  static String rupiah(int number) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }

  static Future<void> startScan() async {
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));
  }

  static Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  /// ================= CONNECT =================
  static Future<void> connect(BluetoothDevice device) async {
    selectedDevice = device;

    await device.connect(autoConnect: false);

    await Future.delayed(const Duration(seconds: 1));

    List<BluetoothService> services = await device.discoverServices();

    for (var service in services) {
      for (var characteristic in service.characteristics) {
        if (characteristic.properties.write ||
            characteristic.properties.writeWithoutResponse) {
          targetCharacteristic = characteristic;
          return;
        }
      }
    }

    throw Exception("Characteristic write tidak ditemukan");
  }

  static Future<void> disconnect() async {
    await selectedDevice?.disconnect();
    selectedDevice = null;
    targetCharacteristic = null;
  }

  /// ================= SAFE WRITE (CHUNKING) =================
  static Future<void> _writeBytes(List<int> bytes) async {
    if (targetCharacteristic == null) {
      throw Exception("Printer belum terhubung");
    }

    const chunkSize = 20; // BLE limit

    for (int i = 0; i < bytes.length; i += chunkSize) {
      final chunk = bytes.sublist(i, min(i + chunkSize, bytes.length));

      await targetCharacteristic!.write(chunk, withoutResponse: true);

      await Future.delayed(const Duration(milliseconds: 100));
    }
  }

  /// ================= BARBER PRINT =================
  static Future<void> printBarber({
    required String shopName,
    required String cashier,
    required String barber,
    required List<Map<String, dynamic>> services,
    required int total,
    required int bayar,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);

    List<int> bytes = [];

    /// HEADER
    bytes += generator.text(
      shopName,
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        width: PosTextSize.size1,
        height: PosTextSize.size1,
      ),
    );

    bytes += generator.text(
      "Kasir : $cashier",
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.text(
      "Barber : $barber",
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.hr();

    /// SERVICES
    for (var item in services) {
      bytes += generator.text(
        item['name'],
        styles: const PosStyles(
          width: PosTextSize.size1,
          height: PosTextSize.size1,
        ),
      );

      bytes += generator.row([
        PosColumn(text: "1 x Rp ${item['price']}", width: 6),
        PosColumn(
          text: "Rp ${item['price']}",
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);

      bytes += generator.emptyLines(1);
    }

    bytes += generator.hr();

    /// TOTAL
    bytes += generator.row([
      PosColumn(text: "TOTAL", width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: "Rp $total",
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    bytes += generator.text("Bayar   : Rp $bayar");
    bytes += generator.text("Kembali : Rp ${bayar - total}");

    /// WIFI INFO
    bytes += generator.hr();
    bytes += generator.text(
      "WIFI : antarsukha1",
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.text(
      "Password : 12341234",
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.feed(1);

    /// FOOTER
    bytes += generator.text(
      "TERIMA KASIH",
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );

    bytes += generator.feed(2);
    bytes += generator.cut();

    print("PRINTING ${bytes.length} bytes");

    await _writeBytes(bytes);
  }

  static Future<void> printAngkringan({
    required String storeName,
    required String cashier,
    required String payment,
    required List<Map<String, dynamic>> items,
    required int total,
    required int bayar,
    required int kembali,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);

    List<int> bytes = [];

    /// HEADER
    bytes += generator.text(
      storeName,
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size1,
        width: PosTextSize.size1,
      ),
    );

    bytes += generator.text(
      "Kasir : $cashier",
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.text(
      "Metode: $payment",
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.hr();

    /// ITEMS
    for (var item in items) {
      bytes += generator.text(
        item['name'],
        styles: const PosStyles(
          width: PosTextSize.size1,
          height: PosTextSize.size1,
        ),
      );

      bytes += generator.row([
        PosColumn(text: "${item['qty']} x ${rupiah(item['price'])}", width: 6),
        PosColumn(
          text: rupiah(item['subtotal']),
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);

      bytes += generator.emptyLines(1);
    }

    bytes += generator.hr();

    /// TOTAL
    bytes += generator.row([
      PosColumn(text: "TOTAL", width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: "Rp $total",
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    bytes += generator.text("Bayar   : ${rupiah(bayar)}");
    bytes += generator.text("Kembali : ${rupiah(kembali)}");

    bytes += generator.hr();
    bytes += generator.text(
      "WIFI : antarsukha1",
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.text(
      "Password : 12341234",
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.feed(2);
    bytes += generator.text(
      "TERIMA KASIH",
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.feed(2);
    bytes += generator.cut();

    await _writeBytes(bytes);
  }

  static Future<void> testPrint() async {
    if (targetCharacteristic == null) {
      throw Exception("Printer belum terhubung");
    }

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);

    List<int> bytes = [];

    bytes += generator.text(
      "TEST PRINT BERHASIL",
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );

    bytes += generator.feed(2);
    bytes += generator.cut();

    await _writeBytes(bytes);
  }
}
