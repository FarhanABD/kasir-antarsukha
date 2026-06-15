import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // 🔥 TAMBAHAN
import '../services/printer_service.dart';

class ReceiptPreviewPage extends StatelessWidget {
  final String storeName;
  final String cashier;
  final String payment;
  final List<Map<String, dynamic>> items;
  final int total;
  final int bayar;
  final Future<void> Function() onPrint;

  const ReceiptPreviewPage({
    super.key,
    required this.storeName,
    required this.cashier,
    required this.payment,
    required this.items,
    required this.total,
    required this.bayar,
    required this.onPrint,
  });

  String rupiah(int number) {
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }

  Widget _row(
    String left,
    String right, {
    bool bold = false,
    double fontSize = 12,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          left,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          right,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: bold
                ? bold
                      ? FontWeight.bold
                      : FontWeight.normal
                : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subTextColor = isDark ? Colors.grey[400] : Colors.grey;

    return Scaffold(
      appBar: AppBar(title: const Text("Preview Struk Angkringan")),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Container(
                width: 288,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                color: isDark ? Colors.black : Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      storeName,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()),
                      style: TextStyle(fontSize: 10, color: subTextColor),
                    ),
                    const Divider(),
                    _row("Kasir", cashier),
                    _row("Bayar", payment),
                    const Divider(),
                    ...items.map((item) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _row(item['name'], rupiah(item['subtotal'])),
                          Text(
                            "${item['qty']} x ${rupiah(item['price'])}",
                            style: TextStyle(fontSize: 10, color: subTextColor),
                          ),
                        ],
                      );
                    }),
                    const Divider(),
                    _row("TOTAL", rupiah(total), bold: true),
                    _row("Bayar", rupiah(bayar)),
                    _row("Kembali", rupiah(bayar - total)),
                    const SizedBox(height: 8),

                    /// 🔥 INFO WIFI
                    const Divider(),
                    const SizedBox(height: 2),
                    const Text(
                      "WIFI : antarsukha1",
                      style: TextStyle(fontSize: 10),
                    ),
                    const Text(
                      "Password : 12341234",
                      style: TextStyle(fontSize: 10),
                    ),

                    const SizedBox(height: 6),
                    const Text("TERIMA KASIH", style: TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ),
          ),

          /// ================= BUTTON AREA =================
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                /// 🔥 TEST PRINTER BUTTON
                ElevatedButton.icon(
                  icon: const Icon(Icons.bluetooth),
                  label: const Text("TEST PRINTER"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () async {
                    try {
                      await PrinterService.testPrint();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Test print berhasil"),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Gagal: $e"),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                ),

                const SizedBox(height: 12),

                /// CETAK STRUK BUTTON
                ElevatedButton.icon(
                  icon: const Icon(Icons.print),
                  label: const Text("CETAK STRUK"),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () async {
                    try {
                      await onPrint();

                      if (context.mounted) {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          '/dashboard',
                          (route) => false,
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Gagal print: $e"),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
