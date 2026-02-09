import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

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
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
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
                width: 288, // 80mm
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
                        fontSize: 16,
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
                    const Text(
                      "TERIMA KASIH 🙏",
                      style: TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ===== BUTTON CETAK =====
          Padding(
            padding: const EdgeInsets.all(12),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.print),
              label: const Text("CETAK STRUK"),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () async {
                await onPrint();

                Navigator.popUntil(context, (route) => route.isFirst);
              },
            ),
          ),
        ],
      ),
    );
  }
}
