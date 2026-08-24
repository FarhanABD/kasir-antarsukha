import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';
import '../services/printer_service.dart';

class LaporanAngkringanPage extends StatefulWidget {
  const LaporanAngkringanPage({super.key});

  @override
  State<LaporanAngkringanPage> createState() => _LaporanAngkringanPageState();
}

class _LaporanAngkringanPageState extends State<LaporanAngkringanPage> {
  Widget _filterChip(String label, VoidCallback onRemove) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(color: Colors.blue)),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 16, color: Colors.blue),
          ),
        ],
      ),
    );
  }

  void showDetailPesanan(Map<String, dynamic> trx) {
    final items = trx['items'] ?? [];

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Detail ${trx['kode_transaksi'] ?? '-'}"),
        content: SizedBox(
          width: 350,
          child: SingleChildScrollView(
            child: items.isEmpty
                ? const Text("Tidak ada detail pesanan")
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Kasir: ${trx['nama_kasir'] ?? '-'}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Metode Pembayaran: ${trx['metode_pembayaran'] ?? '-'}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),

                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(item['menu']?['nama'] ?? '-'),
                            subtitle: Text(
                              "${item['qty']} x ${rupiah(item['harga'])}",
                            ),
                            trailing: Text(
                              rupiah(item['subtotal']),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          );
                        },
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
                            rupiah(trx['total']),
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
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tutup"),
          ),

          ElevatedButton.icon(
            icon: const Icon(Icons.print),
            label: const Text("Print Resi"),
            onPressed: () async {
              try {
                final items = (trx['items'] as List).map((e) {
                  return {
                    "name": e['menu']?['nama'] ?? '-',
                    "qty": toInt(e['qty']),
                    "price": toInt(e['harga']),
                    "subtotal": toInt(e['subtotal']),
                  };
                }).toList();

                await PrinterService.printAngkringan(
                  storeName: "ANGKRINGAN ANTARSUKHA",
                  cashier: trx['nama_kasir'] ?? '-',
                  payment: trx['metode_pembayaran'] ?? '-',
                  items: items,
                  total: toInt(trx['total']),
                  bayar: toInt(trx['jumlah_bayar']),
                  kembali: toInt(trx['kembalian']),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Berhasil print resi")),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text("Gagal print: $e")));
                }
              }
            },
          ),
        ],
      ),
    );
  }

  int toInt(dynamic value) {
    return (double.tryParse(value.toString()) ?? 0).toInt();
  }

  List data = [];
  String? kasir;
  DateTime? tanggal;
  String? metodePembayaran;
  bool isLoading = false;

  final List<String> kasirList = ["Caca", "Randi", "Hiba", "Balqis"];
  final List<String> metodeList = ["Cash", "QRIS"];

  String rupiah(dynamic number) {
    final value = double.tryParse(number.toString()) ?? 0;
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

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

  int totalPendapatan = 0;
  int totalTransaksi = 0;

  Future loadData() async {
    setState(() {
      isLoading = true;
    });

    final res = await ApiService.fetchAngkringanTransactions(
      kasir: kasir,
      tanggal: tanggal != null
          ? DateFormat('yyyy-MM-dd').format(tanggal!)
          : null,
      metodePembayaran: metodePembayaran,
    );

    List rawList = res is List ? res : [];
    if (metodePembayaran != null) {
      rawList = rawList.where((item) {
        final m = item['metode_pembayaran']?.toString().toUpperCase() ?? '';
        return m == metodePembayaran!.toUpperCase();
      }).toList();
    }

    if (mounted) {
      setState(() {
        isLoading = false;
        data = rawList;
        totalTransaksi = rawList.length;
        totalPendapatan = rawList.fold(0, (sum, item) {
          final value = double.tryParse(item['total'].toString()) ?? 0;
          return sum + value.toInt();
        });
      });
    }
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  List<Map<String, dynamic>> _calculateTopSellingMenus() {
    final Map<String, Map<String, dynamic>> menuMap = {};

    for (final trx in data) {
      final items = trx['items'];
      if (items is List) {
        for (final item in items) {
          final menuName = item['menu']?['nama']?.toString() ?? 'Menu Tidak Dikenal';
          final qty = toInt(item['qty']);
          final harga = toInt(item['harga']);
          final subtotal = toInt(item['subtotal']) > 0 ? toInt(item['subtotal']) : (qty * harga);

          if (!menuMap.containsKey(menuName)) {
            menuMap[menuName] = {
              'nama': menuName,
              'qty': 0,
              'subtotal': 0,
            };
          }
          menuMap[menuName]!['qty'] = (menuMap[menuName]!['qty'] as int) + qty;
          menuMap[menuName]!['subtotal'] = (menuMap[menuName]!['subtotal'] as int) + subtotal;
        }
      }
    }

    final result = menuMap.values.toList();
    result.sort((a, b) => (b['qty'] as int).compareTo(a['qty'] as int));
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Laporan Angkringan"),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.receipt_long), text: "Daftar Transaksi"),
              Tab(icon: Icon(Icons.stars_rounded), text: "Menu Terlaris"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildDaftarTransaksiTab(),
            _buildMenuTerlarisTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildDaftarTransaksiTab() {
    return Column(
      children: [
        /// FILTER
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// ROW FILTER
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      hint: const Text("Kasir"),
                      value: kasir,
                      isExpanded: true,
                      items: kasirList.map((e) {
                        return DropdownMenuItem(value: e, child: Text(e));
                      }).toList(),
                      onChanged: (v) {
                        setState(() {
                          kasir = v;
                        });
                        loadData();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      hint: const Text("Metode"),
                      value: metodePembayaran,
                      isExpanded: true,
                      items: metodeList.map((e) {
                        return DropdownMenuItem(value: e, child: Text(e));
                      }).toList(),
                      onChanged: (v) {
                        setState(() {
                          metodePembayaran = v;
                        });
                        loadData();
                      },
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.date_range),
                    tooltip: "Filter Tanggal",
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
                    tooltip: "Reset Filter",
                    onPressed: () {
                      setState(() {
                        kasir = null;
                        tanggal = null;
                        metodePembayaran = null;
                      });
                      loadData();
                    },
                  ),
                ],
              ),

              const SizedBox(height: 8),

              /// FILTER INDICATOR
              if (kasir != null || tanggal != null || metodePembayaran != null)
                Wrap(
                  children: [
                    if (kasir != null)
                      _filterChip("Kasir: $kasir", () {
                        setState(() => kasir = null);
                        loadData();
                      }),

                    if (metodePembayaran != null)
                      _filterChip("Metode: $metodePembayaran", () {
                        setState(() => metodePembayaran = null);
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

        /// RINGKASAN PENJUALAN
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Colors.blue, Colors.indigo],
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

        /// LIST DATA
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : data.isEmpty
                  ? const Center(
                      child: Text("Tidak ada data transaksi"),
                    )
                  : ListView.builder(
                      itemCount: data.length,
                      itemBuilder: (context, index) {
                        if (index >= data.length) return const SizedBox();

                        final trx = data[index];

                        return Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              /// CARD UTAMA
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: Colors.grey[900],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      trx['kode_transaksi'] ?? "-",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      "Kasir: ${trx['nama_kasir'] ?? '-'} • Metode: ${trx['metode_pembayaran'] ?? '-'}",
                                      style: const TextStyle(color: Colors.white70),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      rupiah(trx['total']),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              /// FLOATING PRINT
                              Positioned(
                                top: 6,
                                right: 6,
                                child: GestureDetector(
                                  onTap: () async {
                                    try {
                                      final items = (trx['items'] as List? ?? []).map((e) {
                                        return {
                                          "name": e['menu']?['nama'] ?? '-',
                                          "qty": toInt(e['qty']),
                                          "price": toInt(e['harga']),
                                          "subtotal": toInt(e['subtotal']),
                                        };
                                      }).toList();

                                      await PrinterService.printAngkringan(
                                        storeName: "ANGKRINGAN ANTARSUKHA",
                                        cashier: trx['nama_kasir'] ?? '-',
                                        payment: trx['metode_pembayaran'] ?? '-',
                                        items: items,
                                        total: toInt(trx['total']),
                                        bayar: toInt(trx['jumlah_bayar']),
                                        kembali: toInt(trx['kembalian']),
                                      );

                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text("Berhasil print resi"),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text("Gagal print: $e")),
                                        );
                                      }
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      color: Colors.green,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.print,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),

                              /// DETAIL BUTTON
                              Positioned(
                                bottom: 10,
                                right: 10,
                                child: GestureDetector(
                                  onTap: () => showDetailPesanan(trx),
                                  child: const Icon(
                                    Icons.arrow_forward_ios,
                                    size: 14,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildMenuTerlarisTab() {
    final topMenus = _calculateTopSellingMenus();
    final int totalQtyAll = topMenus.fold(0, (sum, item) => sum + (item['qty'] as int));
    final int totalRevenueAll = topMenus.fold(0, (sum, item) => sum + (item['subtotal'] as int));
    final int maxQty = topMenus.isNotEmpty ? (topMenus.first['qty'] as int) : 1;

    return Column(
      children: [
        /// FILTER PERIODE CONTROL & INFORMATION
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          color: Colors.grey[900]?.withValues(alpha: 0.5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.analytics_outlined, color: Colors.amber, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        tanggal != null
                            ? "Periode: ${DateFormat('dd MMMM yyyy').format(tanggal!)}"
                            : "Periode: Semua Penjualan",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      side: const BorderSide(color: Colors.amber),
                    ),
                    icon: const Icon(Icons.calendar_month, size: 16, color: Colors.amber),
                    label: Text(
                      tanggal == null ? "Pilih Tanggal" : "Ubah Tanggal",
                      style: const TextStyle(color: Colors.amber, fontSize: 12),
                    ),
                    onPressed: () async {
                      DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: tanggal ?? DateTime.now(),
                        firstDate: DateTime(2023),
                        lastDate: DateTime(2030),
                      );

                      if (picked != null) {
                        setState(() => tanggal = picked);
                        loadData();
                      }
                    },
                  ),
                ],
              ),
              if (tanggal != null) ...[
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () {
                    setState(() => tanggal = null);
                    loadData();
                  },
                  child: const Text(
                    "Tampilkan Semua Periode (Reset Filter Tanggal)",
                    style: TextStyle(
                      color: Colors.blue,
                      fontSize: 12,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        /// HIGHLIGHT HEADER CARDS
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: [Colors.amber.shade800, Colors.deepOrange.shade800],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _summaryItem("Total Porsi", "$totalQtyAll pcs"),
              _summaryItem(
                "Menu #1",
                topMenus.isNotEmpty ? topMenus.first['nama'].toString() : "-",
              ),
              _summaryItem("Omset Menu", rupiah(totalRevenueAll)),
            ],
          ),
        ),

        /// LIST RANKING MENU TERLARIS
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : topMenus.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.no_food_outlined, size: 48, color: Colors.white38),
                          SizedBox(height: 12),
                          Text(
                            "Belum ada data menu terjual",
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: topMenus.length,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      itemBuilder: (context, index) {
                        final item = topMenus[index];
                        final rank = index + 1;
                        final qty = item['qty'] as int;
                        final subtotal = item['subtotal'] as int;
                        final double ratio = maxQty > 0 ? (qty / maxQty) : 0.0;
                        final double percentage = totalQtyAll > 0 ? (qty / totalQtyAll) * 100 : 0.0;

                        // Rank styling & Medals
                        Widget medalWidget;
                        Color rankBorderColor = Colors.transparent;
                        Color bgCardColor = Colors.grey[900]!;

                        if (rank == 1) {
                          medalWidget = const Text("🥇", style: TextStyle(fontSize: 22));
                          rankBorderColor = Colors.amber;
                          bgCardColor = const Color(0xFF2E2714);
                        } else if (rank == 2) {
                          medalWidget = const Text("🥈", style: TextStyle(fontSize: 22));
                          rankBorderColor = Colors.grey;
                        } else if (rank == 3) {
                          medalWidget = const Text("🥉", style: TextStyle(fontSize: 22));
                          rankBorderColor = Colors.brown.shade400;
                        } else {
                          medalWidget = CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.white12,
                            child: Text(
                              "#$rank",
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: bgCardColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: rankBorderColor,
                              width: rank == 1 ? 1.5 : 0.8,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  medalWidget,
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item['nama'].toString(),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: rank == 1 ? 16 : 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          "$qty porsi • Total ${rupiah(subtotal)}",
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        "${percentage.toStringAsFixed(1)}%",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: rank == 1 ? Colors.amber : Colors.greenAccent,
                                        ),
                                      ),
                                      const Text(
                                        "kontribusi",
                                        style: TextStyle(fontSize: 10, color: Colors.white54),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              /// VISUAL PROGRESS BAR
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 6,
                                  backgroundColor: Colors.white10,
                                  color: rank == 1
                                      ? Colors.amber
                                      : rank == 2
                                          ? Colors.blueAccent
                                          : rank == 3
                                              ? Colors.orangeAccent
                                              : Colors.lightBlue,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
