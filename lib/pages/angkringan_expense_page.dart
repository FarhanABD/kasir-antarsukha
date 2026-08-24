import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../models/angkringan_expense_model.dart';
import '../services/api_service.dart';

class AngkringanExpensePage extends StatefulWidget {
  const AngkringanExpensePage({super.key});

  @override
  State<AngkringanExpensePage> createState() => _AngkringanExpensePageState();
}

class _AngkringanExpensePageState extends State<AngkringanExpensePage> {
  List<AngkringanExpenseModel> expenses = [];
  bool loading = true;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    loadExpenses();
  }

  Future<void> loadExpenses() async {
    setState(() => loading = true);
    try {
      final data = await ApiService.fetchAngkringanExpenses();
      setState(() {
        expenses = data;
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal memuat pengeluaran: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  String rupiah(dynamic number) {
    final value = double.tryParse(number.toString()) ?? 0;
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }

  String formatDate(DateTime dateTime) {
    return DateFormat('dd MMM yyyy, HH:mm').format(dateTime);
  }

  // Upload receipt process
  Future<void> _pickAndUploadReceipt(AngkringanExpenseModel expense) async {
    // Show dialog to choose camera or gallery
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  "Pilih Sumber Foto Bukti Resi",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.orange),
                title: const Text("Kamera"),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.orange),
                title: const Text("Galeri"),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );

    if (source == null) return;

    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1080,
      maxHeight: 1080,
      imageQuality: 80,
    );

    if (pickedFile == null) return;

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text("Mengunggah resi..."),
              ],
            ),
          ),
        ),
      ),
    );

    final String? errorMsg = await ApiService.uploadAngkringanExpenseReceipt(
      expense.id,
      pickedFile,
    );

    if (!mounted) return;
    Navigator.pop(context); // Close loading dialog

    if (errorMsg == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Bukti resi berhasil diunggah, status disetujui!"),
          backgroundColor: Colors.green,
        ),
      );
      loadExpenses();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Gagal mengunggah bukti resi: $errorMsg"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Preview receipt image
  void _previewReceipt(String path) {
    // Construct base URL for images
    final baseUrl = ApiService.baseUrl.replaceAll('/api', '');
    final imageUrl = "$baseUrl/storage/$path";

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: const Text("Bukti Resi"),
                backgroundColor: Colors.transparent,
                elevation: 0,
                foregroundColor: Colors.black,
                automaticallyImplyLeading: false,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
              InteractiveViewer(
                maxScale: 4.0,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 250,
                      color: Colors.grey.shade100,
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.broken_image, size: 48, color: Colors.grey),
                            SizedBox(height: 8),
                            Text("Gambar tidak dapat dimuat"),
                          ],
                        ),
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      height: 250,
                      color: Colors.grey.shade100,
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  // Open Form to add new expense
  void _openAddExpenseForm() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    final dateController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    String? selectedKasir = 'Caca'; // Default
    DateTime selectedDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Form Pengajuan Pengeluaran",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const Divider(height: 24),
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: "Nama Pengeluaran / Bahan",
                          hintText: "Contoh: Beli Susu UHT 5 Box",
                          prefixIcon: Icon(Icons.shopping_bag_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return "Nama pengeluaran wajib diisi";
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      
                      // Tanggal Pengeluaran (Moved up and formatted as Date Only)
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: dateController,
                              readOnly: true,
                              textAlign: TextAlign.center,
                              decoration: const InputDecoration(
                                labelText: "Tanggal Pengeluaran",
                                prefixIcon: Icon(Icons.calendar_today_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(2025),
                                lastDate: DateTime(2030),
                              );
                              if (pickedDate != null) {
                                selectedDate = pickedDate;
                                setModalState(() {
                                  dateController.text =
                                      DateFormat('yyyy-MM-dd').format(selectedDate);
                                });
                              }
                            },
                            child: const Text("Pilih", style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Jumlah (Nominal Rupiah)",
                          hintText: "Contoh: 150000",
                          prefixIcon: Icon(Icons.money_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return "Jumlah nominal wajib diisi";
                          }
                          final parsed = int.tryParse(value);
                          if (parsed == null || parsed <= 0) {
                            return "Masukkan nominal angka yang valid (> 0)";
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: selectedKasir,
                        decoration: const InputDecoration(
                          labelText: 'Nama Kasir Pengaju',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        items: ['Caca', 'Randi', 'Hiba', 'Balqis']
                            .map((e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e),
                                ))
                            .toList(),
                        onChanged: (v) {
                          setModalState(() {
                            selectedKasir = v;
                          });
                        },
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () async {
                          if (formKey.currentState!.validate()) {
                            Navigator.pop(context); // Close sheet
                            _submitExpense(
                              nameController.text,
                              int.parse(amountController.text),
                              dateController.text,
                              selectedKasir,
                            );
                          }
                        },
                        child: const Text(
                          "KIRIM PENGAJUAN",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Submit expense via API
  Future<void> _submitExpense(String name, int amount, String date, String? cashier) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    final success = await ApiService.createAngkringanExpense(
      namaPengeluaran: name,
      jumlah: amount,
      tanggal: date,
      namaKasir: cashier,
    );

    if (!mounted) return;
    Navigator.pop(context); // Close progress indicator

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Pengajuan pengeluaran berhasil dikirim!"),
          backgroundColor: Colors.green,
        ),
      );
      loadExpenses();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Gagal mengirim pengajuan pengeluaran"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    int totalExpenseVal = expenses
        .where((e) => e.status == 'approved')
        .fold(0, (sum, item) => sum + item.jumlah);
    int pendingCount = expenses.where((e) => e.status == 'pengajuan').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Pengeluaran Angkringan"),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // SUMMARY STATISTICS HEADER CARD
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? Colors.orange.withValues(alpha: 0.15) : Colors.orange.shade50,
              border: Border(
                bottom: BorderSide(color: isDark ? Colors.orange.shade900 : Colors.orange.shade200, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Card(
                    color: isDark ? Colors.grey.shade900 : Colors.white,
                    elevation: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Total Terbayar (Approved)",
                            style: TextStyle(
                              fontSize: 12, 
                              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            rupiah(totalExpenseVal),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Card(
                    color: isDark ? Colors.grey.shade900 : Colors.white,
                    elevation: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Butuh Resi (Pengajuan)",
                            style: TextStyle(
                              fontSize: 12, 
                              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                "$pendingCount",
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "transaksi",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark ? Colors.white70 : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // LIST OF EXPENSES
          Expanded(
            child: RefreshIndicator(
              onRefresh: loadExpenses,
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : expenses.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey),
                              SizedBox(height: 12),
                              Text(
                                "Belum ada pengeluaran hari ini",
                                style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: expenses.length,
                          itemBuilder: (context, index) {
                            final exp = expenses[index];
                            Color statusColor = Colors.orange;
                            String statusText = "Pengajuan";

                            if (exp.status == 'approved') {
                              statusColor = Colors.green;
                              statusText = "Approved";
                            } else if (exp.status == 'rejected') {
                              statusColor = Colors.red;
                              statusText = "Rejected";
                            }

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            exp.namaPengeluaran,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          rupiah(exp.jumlah),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(Icons.access_time, size: 14, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Text(
                                          formatDate(exp.tanggal),
                                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                                        ),
                                        const SizedBox(width: 12),
                                        const Icon(Icons.person_outline, size: 14, color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Text(
                                          exp.namaKasir ?? "-",
                                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 24),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        // Status badge
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: statusColor.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(color: statusColor),
                                          ),
                                          child: Text(
                                            statusText,
                                            style: TextStyle(
                                              color: statusColor,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),

                                        // Actions
                                        Row(
                                          children: [
                                            if (exp.buktiResi != null && exp.buktiResi!.isNotEmpty)
                                              TextButton.icon(
                                                onPressed: () => _previewReceipt(exp.buktiResi!),
                                                icon: const Icon(Icons.image_outlined, size: 18),
                                                label: const Text("Lihat Resi"),
                                                style: TextButton.styleFrom(
                                                  foregroundColor: Colors.blue,
                                                ),
                                              ),
                                            if (exp.status == 'pengajuan') ...[
                                              const SizedBox(width: 8),
                                              ElevatedButton.icon(
                                                onPressed: () => _pickAndUploadReceipt(exp),
                                                icon: const Icon(Icons.upload_file, size: 18),
                                                label: const Text("Upload Resi"),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.orange,
                                                  foregroundColor: Colors.white,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        )
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.orange,
        onPressed: _openAddExpenseForm,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Tambah Pengajuan", style: TextStyle(color: Colors.white)),
      ),
    );
  }
}
