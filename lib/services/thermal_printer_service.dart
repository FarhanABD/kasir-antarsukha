import 'dart:typed_data';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThermalPrinterService {
  static final BlueThermalPrinter printer = BlueThermalPrinter.instance;
  static const String _savedMacKey = "saved_printer_mac";

  /// ================= AUTO CONNECT =================
  static Future<bool> autoConnect() async {
    try {
      if (await printer.isConnected == true) {
        return true;
      }

      final prefs = await SharedPreferences.getInstance();
      final savedMac = prefs.getString(_savedMacKey);

      final devices = await printer.getBondedDevices();
      if (devices.isEmpty) {
        print("❌ Tidak ada device bluetooth ter-pair");
        return false;
      }

      BluetoothDevice? target;

      // 1️⃣ Prioritas MAC yang disimpan
      if (savedMac != null) {
        for (var d in devices) {
          if (d.address == savedMac) {
            target = d;
            break;
          }
        }
      }

      // 2️⃣ Fallback: cari nama printer (KASSEN / Q300)
      target ??= devices.firstWhere(
        (d) =>
            (d.name ?? '').toUpperCase().contains('KASSEN') ||
            (d.name ?? '').toUpperCase().contains('Q300'),
        orElse: () => devices.first,
      );

      await printer.connect(target);

      await Future.delayed(const Duration(seconds: 2));

      if (await printer.isConnected == true) {
        await prefs.setString(_savedMacKey, target.address!);
        print("✅ Printer connected: ${target.name}");
        return true;
      }

      print("❌ Gagal connect printer");
      return false;
    } catch (e) {
      print("🔥 AutoConnect Error: $e");
      return false;
    }
  }

  /// ================= PRINT STRUK =================
  static Future<void> printStruk({
    required String storeName,
    required String cashier,
    required String payment,
    required List<Map<String, dynamic>> items,
    required int total,
    required int bayar,
  }) async {
    final connected = await autoConnect();
    if (!connected) {
      throw Exception("Printer belum terhubung");
    }

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    List<int> bytes = [];

    bytes += generator.text(
      storeName,
      styles: PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
      ),
    );

    bytes += generator.text(
      DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()),
      styles: PosStyles(align: PosAlign.center),
    );

    bytes += generator.hr();

    bytes += generator.text("Kasir : $cashier");
    bytes += generator.text("Bayar : $payment");
    bytes += generator.hr();

    for (var item in items) {
      bytes += generator.row([
        PosColumn(text: item['name'], width: 8),
        PosColumn(
          text: rupiah(item['subtotal']),
          width: 4,
          styles: PosStyles(align: PosAlign.right),
        ),
      ]);

      bytes += generator.text(
        "${item['qty']} x ${rupiah(item['price'])}",
        styles: PosStyles(fontType: PosFontType.fontA),
      );
    }

    bytes += generator.hr();

    bytes += generator.row([
      PosColumn(text: "TOTAL", width: 8, styles: PosStyles(bold: true)),
      PosColumn(
        text: rupiah(total),
        width: 4,
        styles: PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    bytes += generator.text("Bayar   : ${rupiah(bayar)}");
    bytes += generator.text("Kembali : ${rupiah(bayar - total)}");

    bytes += generator.feed(2);
    bytes += generator.text(
      "TERIMA KASIH 🙏",
      styles: PosStyles(align: PosAlign.center),
    );

    bytes += generator.cut();

    printer.writeBytes(Uint8List.fromList(bytes));
  }

  static String rupiah(int number) {
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }
}
