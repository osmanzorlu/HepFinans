import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/expense_model.dart';
import '../models/account_model.dart';
import '../services/database_helper.dart';

class ExpenseScreen extends StatefulWidget {
  final VoidCallback? onExpenseAdded;

  const ExpenseScreen({super.key, this.onExpenseAdded});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  List<Expense> _expenses = [];
  List<Account> _accounts = [];
  bool _isLoading = true;
  bool _showChart = false;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final expenseData = await DatabaseHelper.instance.readAllExpenses();
    final accountData = await DatabaseHelper.instance.getAccounts();

    final List<Expense> sortedList = List.from(expenseData);
    sortedList.sort((a, b) {
      if (a.id != null && b.id != null) {
        return b.id!.compareTo(a.id!);
      }
      final timeA = DateTime.tryParse(a.date)?.millisecondsSinceEpoch ?? 0;
      final timeB = DateTime.tryParse(b.date)?.millisecondsSinceEpoch ?? 0;
      return timeB.compareTo(timeA);
    });

    setState(() {
      _expenses = sortedList;
      _accounts = accountData;
      _isLoading = false;
    });
  }

  Future<void> _addExpense({
    required String title,
    required double amount,
    required String category,
    required int accountId,
  }) async {
    final now = DateTime.now();
    final dateStr = now.toIso8601String();

    final newExpense = Expense(
      title: title,
      amount: amount,
      date: dateStr,
      category: category,
      accountId: accountId,
    );

    await DatabaseHelper.instance.createExpense(newExpense);
    widget.onExpenseAdded?.call();
    _loadData();
  }

  Future<void> _deleteExpense(int id) async {
    await DatabaseHelper.instance.deleteExpense(id);
    widget.onExpenseAdded?.call();
    _loadData();
  }

  // TÜM SÖZDİZİMİ (SYNTAX) VE KLAVYE HATALARI BURADA DÜZELTİLDİ:
  Future<void> _exportToPDF() async {
    if (_expenses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Dışa aktarılacak harcama bulunamadı!'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isExporting = true);

    try {
      final pdf = pw.Document();
      final baseFont = pw.Font.helvetica();
      final boldFont = pw.Font.helveticaBold();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return [
              // `pw.EdgeInsets.bottom` düzeltildi -> `pw.EdgeInsets.only(bottom: 8)` yapıldı
              pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 8),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                      bottom:
                          pw.BorderSide(color: PdfColors.grey300, width: 2)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment
                      .spaceBetween, // `mainpw` hatası düzeltildi
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text("FINANSAL RAPOR",
                            style: pw.TextStyle(
                                font: boldFont,
                                fontSize: 24,
                                color: PdfColors.red900)),
                        pw.SizedBox(height: 4),
                        pw.Text("Aylik Gider ve Harcama Detaylari",
                            style: pw.TextStyle(
                                font: baseFont,
                                fontSize: 12,
                                color: PdfColors.grey700)),
                      ],
                    ),
                    pw.Text(
                      _formatDate(DateTime.now().toIso8601String()),
                      style: pw.TextStyle(
                          font: baseFont,
                          fontSize: 10,
                          color: PdfColors.grey600),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 24),

              // Özet Bilgi Kutusu
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment
                      .spaceBetween, // `mainpw` hatası düzeltildi
                  children: [
                    pw.Text("Toplam Harcama Kalemi:",
                        style: pw.TextStyle(font: boldFont, fontSize: 12)),
                    pw.Text("${_expenses.length} Adet",
                        style: pw.TextStyle(font: baseFont, fontSize: 12)),
                    pw.Text("Toplam Gider:",
                        style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 12,
                            color: PdfColors.red900)),
                    pw.Text("${_totalMonthlyExpense.toStringAsFixed(2)} TL",
                        style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 14,
                            color: PdfColors.red900)),
                  ],
                ),
              ),
              pw.SizedBox(height: 24),

              // Harcama Geçmişi Tablosu
              pw.Text("Harcama Listesi",
                  style: pw.TextStyle(
                      font: boldFont, fontSize: 14, color: PdfColors.grey800)),
              pw.SizedBox(height: 8),
              pw.Table(
                border:
                    pw.TableBorder.all(color: PdfColors.grey200, width: 0.5),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(2),
                  2: const pw.FlexColumnWidth(2),
                  3: const pw.FlexColumnWidth(2),
                  4: const pw.FlexColumnWidth(2),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.red900),
                    children: [
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text("Acıklama",
                              style: pw.TextStyle(
                                  font: boldFont,
                                  color: PdfColors.white,
                                  fontSize: 10))),
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text("Kategori",
                              style: pw.TextStyle(
                                  font: boldFont,
                                  color: PdfColors.white,
                                  fontSize: 10))),
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text("Hesap",
                              style: pw.TextStyle(
                                  font: boldFont,
                                  color: PdfColors.white,
                                  fontSize: 10))),
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text("Tarih",
                              style: pw.TextStyle(
                                  font: boldFont,
                                  color: PdfColors.white,
                                  fontSize: 10))),
                      pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text("Tutar",
                              style: pw.TextStyle(
                                  font: boldFont,
                                  color: PdfColors.white,
                                  fontSize: 10))),
                    ],
                  ),
                  ..._expenses.map((expense) {
                    return pw.TableRow(
                      children: [
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(expense.title,
                                style:
                                    pw.TextStyle(font: baseFont, fontSize: 9))),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(expense.category,
                                style:
                                    pw.TextStyle(font: baseFont, fontSize: 9))),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(_getAccountName(expense.accountId),
                                style:
                                    pw.TextStyle(font: baseFont, fontSize: 9))),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(_formatDate(expense.date),
                                style:
                                    pw.TextStyle(font: baseFont, fontSize: 9))),
                        pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(
                                "-${expense.amount.toStringAsFixed(2)} TL",
                                style: pw.TextStyle(
                                    font: boldFont,
                                    fontSize: 9,
                                    color: PdfColors.red700))),
                      ],
                    );
                  }),
                ],
              ),
            ];
          },
        ),
      );

      final output = await getTemporaryDirectory();
      final file = File("${output.path}/finansal_rapor.pdf");
      await file.writeAsBytes(await pdf.save());

      // Async güvenlik uyarısı düzeltildi: `mounted` kontrolü eklendi
      if (!mounted) return;

      await Share.shareXFiles([XFile(file.path)],
          text: 'Finansal Harcama Raporu (PDF)');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Rapor oluşturulurken hata oluştu: $e'),
            backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  double get _totalMonthlyExpense {
    return _expenses.fold(0.0, (sum, item) => sum + item.amount);
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Fatura - Elektrik':
        return Icons.flash_on;
      case 'Fatura - Isınma':
        return Icons.local_fire_department;
      case 'Fatura - İnternet':
        return Icons.wifi;
      case 'Fatura - Su':
        return Icons.water_drop;
      case 'Fatura - Telefon':
        return Icons.phone_android;
      case 'Fatura - TV':
        return Icons.tv;
      case 'Eğitim':
        return Icons.school;
      case 'Eğlence':
        return Icons.sports_esports;
      case 'Ev & Tadilat':
        return Icons.build;
      case 'Evcil Hayvan':
        return Icons.pets;
      case 'Giyim':
        return Icons.checkroom;
      case 'Kira':
        return Icons.home;
      case 'Aidat':
        return Icons.corporate_fare;
      case 'Kişisel Bakım':
        return Icons.content_cut;
      case 'Seyahat':
        return Icons.flight;
      case 'Ulaşım / Araba':
        return Icons.directions_car;
      case 'Market':
        return Icons.shopping_cart;
      case 'Çocuk':
        return Icons.child_care;
      default:
        return Icons.more_horiz;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Fatura - Elektrik':
        return Colors.amber;
      case 'Fatura - Isınma':
        return Colors.orange;
      case 'Fatura - İnternet':
        return Colors.indigo;
      case 'Fatura - Su':
        return Colors.blue;
      case 'Fatura - Telefon':
        return Colors.teal;
      case 'Fatura - TV':
        return Colors.cyan;
      case 'Eğitim':
        return Colors.purple;
      case 'Eğlence':
        return Colors.pink;
      case 'Ev & Tadilat':
        return Colors.brown;
      case 'Evcil Hayvan':
        return Colors.green;
      case 'Giyim':
        return Colors.deepOrange;
      case 'Kira':
        return Colors.blueGrey;
      case 'Aidat':
        return Colors.grey;
      case 'Kişisel Bakım':
        return Colors.lightGreen;
      case 'Seyahat':
        return Colors.purpleAccent;
      case 'Ulaşım / Araba':
        return Colors.blueAccent;
      case 'Market':
        return Colors.orange;
      case 'Çocuk':
        return Colors.lime;
      default:
        return Colors.black45;
    }
  }

  String _getAccountName(int id) {
    final acc = _accounts.cast<Account?>().firstWhere(
          (a) => a?.id == id,
          orElse: () => null,
        );
    return acc?.name ?? "Bilinmeyen Hesap";
  }

  String _formatDate(String dateStr) {
    try {
      final parsedDate = DateTime.tryParse(dateStr);
      if (parsedDate == null) return dateStr;

      final List<String> months = [
        "Ocak",
        "Şubat",
        "Mart",
        "Nisan",
        "Mayıs",
        "Haziran",
        "Temmuz",
        "Ağustos",
        "Eylül",
        "Ekim",
        "Kasım",
        "Aralık"
      ];

      return "${parsedDate.day} ${months[parsedDate.month - 1]} ${parsedDate.year}";
    } catch (e) {
      return dateStr;
    }
  }

  List<PieChartSectionData> _buildChartSections() {
    if (_expenses.isEmpty) return [];

    Map<String, double> categoryMap = {};
    for (var expense in _expenses) {
      categoryMap[expense.category] =
          (categoryMap[expense.category] ?? 0) + expense.amount;
    }

    return categoryMap.entries.map((entry) {
      final color = _getCategoryColor(entry.key);
      final double percentage = _totalMonthlyExpense > 0
          ? (entry.value / _totalMonthlyExpense) * 100
          : 0;

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: percentage >= 8 ? '%${percentage.toStringAsFixed(0)}' : '',
        radius: 35,
        titleStyle: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }

  Widget _buildChartIndicators() {
    Map<String, double> categoryMap = {};
    for (var expense in _expenses) {
      categoryMap[expense.category] =
          (categoryMap[expense.category] ?? 0) + expense.amount;
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: categoryMap.keys.map((category) {
        final color = _getCategoryColor(category);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.15), width: 0.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                category,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSummaryCard() {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              Colors.red.withValues(alpha: 0.85),
              Colors.deepOrange.withValues(alpha: 0.85)
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 32),
                const Row(
                  children: [
                    Icon(Icons.trending_down, color: Colors.white70, size: 20),
                    SizedBox(width: 8),
                    Text("Aylık Toplam Gider",
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
                IconButton(
                  onPressed: () => setState(() => _showChart = !_showChart),
                  icon: Icon(
                      _showChart
                          ? Icons.insert_chart
                          : Icons.insert_chart_outlined,
                      color: Colors.white,
                      size: 22),
                  tooltip: "Grafik Görünümü",
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "${_totalMonthlyExpense.toStringAsFixed(2)} TL",
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(12)),
              child: Text("Toplam Harcama Sayısı: ${_expenses.length} Adet",
                  style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ),
            if (_showChart && _expenses.isNotEmpty) ...[
              const Divider(color: Colors.white24, height: 24, thickness: 1),
              SizedBox(
                height: 130,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 30,
                    sections: _buildChartSections(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildChartIndicators(),
              const Divider(color: Colors.white24, height: 24, thickness: 1),
              SizedBox(
                width: double.infinity,
                height: 38,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _isExporting ? null : _exportToPDF,
                  icon: _isExporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.picture_as_pdf, size: 18),
                  label: Text(
                    _isExporting
                        ? "Rapor Hazırlanıyor..."
                        : "Raporu Dışa Aktar (PDF)",
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddExpenseSheet() {
    if (_accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Önce Hesaplar sayfasından bir hesap eklemelisiniz!'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    final titleController = TextEditingController();
    final amountController = TextEditingController();
    String selectedCategory = 'Market';
    int selectedAccountId = _accounts.first.id!;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                  top: 24,
                  left: 20,
                  right: 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Yeni Gider/Harcama Ekle",
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                          labelText: "Harcama Açıklaması",
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12))),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedCategory,
                            decoration: InputDecoration(
                                labelText: "Kategori",
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12))),
                            items: [
                              'Market',
                              'Fatura',
                              'Eğlence',
                              'Ulaşım',
                              'Giyim',
                              'Kira/Ev'
                            ].map((cat) {
                              return DropdownMenuItem(
                                  value: cat, child: Text(cat));
                            }).toList(),
                            onChanged: (value) =>
                                setSheetState(() => selectedCategory = value!),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedAccountId,
                            decoration: InputDecoration(
                                labelText: "Ödenen Hesap",
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12))),
                            items: _accounts.map((acc) {
                              return DropdownMenuItem<int>(
                                  value: acc.id, child: Text(acc.name));
                            }).toList(),
                            onChanged: (value) =>
                                setSheetState(() => selectedAccountId = value!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                          labelText: "Tutar (TL)",
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12))),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          if (titleController.text.isNotEmpty &&
                              amountController.text.isNotEmpty) {
                            _addExpense(
                              title: titleController.text,
                              amount:
                                  double.tryParse(amountController.text) ?? 0.0,
                              category: selectedCategory,
                              accountId: selectedAccountId,
                            );
                            Navigator.pop(context);
                          }
                        },
                        child: const Text("Harcamayı Kaydet",
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildSummaryCard(),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Harcama Geçmişi (En Yeni)",
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54)),
                  ),
                ),
                Expanded(
                  child: _expenses.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.money_off,
                                  size: 48, color: Colors.grey.shade400),
                              const SizedBox(height: 12),
                              Text("Henüz bir harcama kaydı eklenmedi.",
                                  style:
                                      TextStyle(color: Colors.grey.shade600)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _expenses.length + 1,
                          itemBuilder: (context, index) {
                            if (index == _expenses.length) {
                              return const SizedBox(height: 85);
                            }

                            final expense = _expenses[index];
                            final color = _getCategoryColor(expense.category);
                            final icon = _getCategoryIcon(expense.category);

                            return Dismissible(
                              key: Key(expense.id.toString()),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: Colors.red,
                                alignment: Alignment.centerRight,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: const Icon(Icons.delete,
                                    color: Colors.white),
                              ),
                              onDismissed: (direction) {
                                _deleteExpense(expense.id!);
                                ScaffoldMessenger.of(context).clearSnackBars();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 3),
                                    content: Text(
                                        "${expense.title} başarıyla silindi."),
                                  ),
                                );
                              },
                              child: Card(
                                elevation: 1.5,
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        color.withValues(alpha: 0.12),
                                    child: Icon(icon, color: color),
                                  ),
                                  title: Text(expense.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  subtitle: Text(
                                    "Hesap: ${_getAccountName(expense.accountId)} • ${_formatDate(expense.date)}",
                                    style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12),
                                  ),
                                  trailing: Text(
                                    "-${expense.amount.toStringAsFixed(2)} TL",
                                    style: const TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddExpenseSheet,
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
