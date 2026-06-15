import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';

class LaporanBarberPage extends StatefulWidget {
  const LaporanBarberPage({super.key});

  @override
  State<LaporanBarberPage> createState() => _LaporanBarberPageState();
}

class _LaporanBarberPageState extends State<LaporanBarberPage> {
  List data = [];

  Widget _filterChip(String label, VoidCallback onRemove) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.purple.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.purple),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(color: Colors.purple)),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 16, color: Colors.purple),
          ),
        ],
      ),
    );
  }

  String? kasir;
  DateTime? tanggal;

  final List<String> kasirList = ["Caca", "Randi", "Hiba", "Balqis"];

  int totalPendapatan = 0;
  int totalTransaksi = 0;

  void showDetailBarber(Map<String, dynamic> trx) {
    final items = trx['items'] ?? [];

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(trx['customer_name'] ?? 'Detail Transaksi'),
        content: SizedBox(
          width: 350,
          child: items.isEmpty
              ? const Text("Tidak ada detail layanan")
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Kasir: ${trx['nama_kasir']}",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "Metode Pembayaran: ${trx['metode_pembayaran']}",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 12),

                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: items.length,
                        itemBuilder: (context, i) {
                          final item = items[i];

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(item['service']?['name'] ?? '-'),
                            trailing: Text(
                              rupiah(item['price']),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const Divider(),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "TOTAL",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          rupiah(trx['total_price']),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tutup"),
          ),
        ],
      ),
    );
  }

  /// FORMAT RUPIAH
  String rupiah(dynamic number) {
    int value = int.parse(number.toString().split('.').first);

    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

  /// SUMMARY ITEM
  Widget _summaryItem(String title, String value) {
    return Column(
      children: [
        Text(title, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  /// LOAD DATA
  Future loadData() async {
    final res = await ApiService.fetchBarberTransactions(
      kasir: kasir,
      tanggal: tanggal != null
          ? DateFormat('yyyy-MM-dd').format(tanggal!)
          : null,
    );

    setState(() {
      data = res;

      final filteredData = res; // 🔥 ini sudah hasil filter dari API

      totalTransaksi = filteredData.length;

      totalPendapatan = filteredData.fold(0, (sum, item) {
        final value = double.tryParse(item['total_price'].toString()) ?? 0;
        return sum + value.toInt();
      });
    });
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Laporan Barber")),

      body: Column(
        children: [
          /// FILTER
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField(
                        hint: const Text("Pilih Kasir"),
                        value: kasir,
                        items: kasirList.map((e) {
                          return DropdownMenuItem(value: e, child: Text(e));
                        }).toList(),
                        onChanged: (v) {
                          setState(() {
                            kasir = v;
                            tanggal = null;
                          });
                          loadData();
                        },
                      ),
                    ),

                    IconButton(
                      icon: const Icon(Icons.date_range),
                      onPressed: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2023),
                          lastDate: DateTime(2030),
                        );

                        if (picked != null) {
                          setState(() => tanggal = picked);
                          loadData();
                        }
                      },
                    ),

                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: () {
                        setState(() {
                          kasir = null;
                          tanggal = null;
                        });
                        loadData();
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                /// 🔥 FILTER ACTIVE
                if (kasir != null || tanggal != null)
                  Wrap(
                    children: [
                      if (kasir != null)
                        _filterChip("Kasir: $kasir", () {
                          setState(() => kasir = null);
                          loadData();
                        }),

                      if (tanggal != null)
                        _filterChip(
                          DateFormat('dd MMM yyyy').format(tanggal!),
                          () {
                            setState(() => tanggal = null);
                            loadData();
                          },
                        ),
                    ],
                  ),
              ],
            ),
          ),

          /// SUMMARY
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Colors.deepPurple, Colors.purple],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _summaryItem("Transaksi", "$totalTransaksi"),
                _summaryItem("Pendapatan", rupiah(totalPendapatan)),
                _summaryItem(
                  "Rata-rata",
                  totalTransaksi == 0
                      ? "Rp 0"
                      : rupiah(totalPendapatan ~/ totalTransaksi),
                ),
              ],
            ),
          ),

          /// EMPTY STATE
          if (data.isEmpty)
            const Expanded(child: Center(child: Text("Tidak ada data")))
          else
            /// LIST DATA
            Expanded(
              child: ListView.builder(
                itemCount: data.length,
                itemBuilder: (context, index) {
                  final trx = data[index];

                  return Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey[900],
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// CUSTOMER
                        Text(
                          trx['customer_name'] ?? '-',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 6),

                        /// KASIR
                        Text(
                          "Kasir: ${trx['nama_kasir'] ?? '-'}",
                          style: const TextStyle(color: Colors.white70),
                        ),

                        const SizedBox(height: 6),

                        /// TOTAL
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              rupiah(trx['total_price']),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.green,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => showDetailBarber(trx),
                              child: const Icon(
                                Icons.arrow_forward_ios,
                                size: 14,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
