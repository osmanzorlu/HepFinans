import 'package:flutter/material.dart';
import '../models/income_model.dart';
import '../models/account_model.dart';
import '../services/database_helper.dart';
import 'package:hepfinans/utils.dart'; // Proje isminiz 'hepfinans' olduğu için yol bu şekildedir.

class IncomeScreen extends StatefulWidget {
  const IncomeScreen({super.key});

  @override
  State<IncomeScreen> createState() => _IncomeScreenState();
}

class _IncomeScreenState extends State<IncomeScreen> {
  List<Income> _incomes = [];
  List<Account> _accounts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // İşte arka plan otomasyon motorunu tam burada tetikliyoruz!
      await DatabaseHelper.instance.checkAndProcessRecurringIncomes();
    } catch (e) {
      // ignore: avoid_print
      logger("Otomasyon hatası: $e");
    }

    final incomeData = await DatabaseHelper.instance.getIncomes();
    final accountData = await DatabaseHelper.instance.getAccounts();
    setState(() {
      _incomes = incomeData;
      _accounts = accountData;
      _isLoading = false;
    });
  }

  Future<void> _addIncome({
    required String title,
    required double amount,
    required String category,
    required int accountId,
    required int isRecurring,
    required int recurringDay,
  }) async {
    final now = DateTime.now();
    final dateStr =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    final newIncome = Income(
      title: title,
      amount: amount,
      date: dateStr,
      category: category,
      accountId: accountId,
      isRecurring: isRecurring,
      recurringDay: recurringDay,
    );

    await DatabaseHelper.instance.insertIncome(newIncome);
    _loadData();
  }

  Future<void> _deleteIncome(int id) async {
    await DatabaseHelper.instance.deleteIncome(id);
    _loadData();
  }

  // 2. ADIM: Gün Filtresi Kaldırılmış Akıllı Aylık Toplam Hesaplayıcı
  double get _totalMonthlyIncome {
    return _incomes.fold(0.0, (sum, item) {
      return sum + item.amount;
    });
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Maaş':
        return Icons.work;
      case 'Kira':
        return Icons.real_estate_agent;
      case 'Burs':
        return Icons.school;
      case 'Harçlık':
        return Icons.family_restroom;
      case 'Yatırım Getirisi':
        return Icons.analytics;
      case 'Freelance':
        return Icons.computer;
      default:
        return Icons.add_card;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Maaş':
        return Colors.teal;
      case 'Kira':
        return Colors.orange;
      case 'Burs':
        return Colors.indigo;
      case 'Harçlık':
        return Colors.pink;
      case 'Yatırım Getirisi':
        return Colors.purple;
      case 'Freelance':
        return Colors.cyan;
      default:
        return Colors.blueGrey;
    }
  }

  String _getAccountName(int id) {
    final acc = _accounts.cast<Account?>().firstWhere(
          (a) => a?.id == id,
          orElse: () => null,
        );
    return acc?.name ?? "Bilinmeyen Hesap";
  }

  Widget _buildSummaryCard() {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [Colors.teal.shade800, Colors.green.shade900],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.trending_up, color: Colors.white70, size: 20),
                SizedBox(width: 8),
                Text(
                  "Aylık Toplam Gelir",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "${_totalMonthlyIncome.toStringAsFixed(2)} TL",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "Aktif Düzenli Kayıt: ${_incomes.where((i) => i.isRecurring == 1).length} Adet",
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddIncomeSheet() {
    if (_accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Önce Hesaplar sayfasından bir hesap eklemelisiniz!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final titleController = TextEditingController();
    final amountController = TextEditingController();
    final dayController = TextEditingController(text: "15");

    String selectedCategory = 'Maaş';
    int selectedAccountId = _accounts.first.id!;
    bool isRecurring = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 24,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Yeni Gelir Kaynağı Ekle",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: "Gelir Başlığı (Örn: Kira Geliri Ev-1)",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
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
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: [
                              'Maaş',
                              'Kira',
                              'Burs',
                              'Harçlık',
                              'Yatırım Getirisi',
                              'Freelance',
                            ]
                                .map(
                                  (cat) => DropdownMenuItem(
                                    value: cat,
                                    child: Text(cat),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                setSheetState(() => selectedCategory = value!),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedAccountId,
                            decoration: InputDecoration(
                              labelText: "Yatacağı Hesap",
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: _accounts.map((acc) {
                              return DropdownMenuItem<int>(
                                value: acc.id,
                                child: Text(acc.name),
                              );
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
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: "Tutar (TL)",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text("Düzenli (Her Ay Tekrarlanan)"),
                      subtitle: Text(
                        isRecurring
                            ? "Her ay otomatik bakiye eklenir"
                            : "Sadece tek seferlik eklenir",
                      ),
                      value: isRecurring,
                      activeThumbColor: Colors.teal,
                      onChanged: (value) =>
                          setSheetState(() => isRecurring = value),
                    ),
                    if (isRecurring) ...[
                      const SizedBox(height: 4),
                      TextField(
                        controller: dayController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: "Her Ayın Hangi Günü? (1 - 31)",
                          helperText:
                              "Örn: Maaş için 15, Kira için 20 yazabilirsiniz.",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal.shade700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          if (titleController.text.isNotEmpty &&
                              amountController.text.isNotEmpty) {
                            final day = int.tryParse(dayController.text) ?? 15;
                            _addIncome(
                              title: titleController.text,
                              amount:
                                  double.tryParse(amountController.text) ?? 0.0,
                              category: selectedCategory,
                              accountId: selectedAccountId,
                              isRecurring: isRecurring ? 1 : 0,
                              recurringDay: isRecurring ? day.clamp(1, 31) : 0,
                            );
                            Navigator.pop(context);
                          }
                        },
                        child: const Text(
                          "Gelir Kaynağını Tanımla",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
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
                    child: Text(
                      "Tanımlı Gelir Düzenleri",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _incomes.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.wallet_membership,
                                size: 48,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                "Henüz bir gelir düzeni eklenmedi.",
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _incomes.length + 1,
                          itemBuilder: (context, index) {
                            if (index == _incomes.length) {
                              return const SizedBox(height: 85);
                            }

                            final income = _incomes[index];
                            final color = _getCategoryColor(income.category);
                            final icon = _getCategoryIcon(income.category);

                            return Dismissible(
                              key: Key(income.id.toString()),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: Colors.red,
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: const Icon(
                                  Icons.delete,
                                  color: Colors.white,
                                ),
                              ),
                              onDismissed: (direction) =>
                                  _deleteIncome(income.id!),
                              child: Card(
                                elevation: 1.5,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: color.withValues(
                                      alpha: 0.12,
                                    ),
                                    child: Icon(icon, color: color),
                                  ),
                                  title: Text(
                                    income.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Hesap: ${_getAccountName(income.accountId)}",
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Icon(
                                            income.isRecurring == 1
                                                ? Icons.autorenew
                                                : Icons.push_pin_outlined,
                                            size: 12,
                                            color: income.isRecurring == 1
                                                ? Colors.green
                                                : Colors.grey,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            income.isRecurring == 1
                                                ? "Her ayın ${income.recurringDay}. günü"
                                                : "Tek seferlik gelir",
                                            style: TextStyle(
                                              color: income.isRecurring == 1
                                                  ? Colors.green.shade700
                                                  : Colors.grey.shade600,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  trailing: Text(
                                    "+${income.amount.toStringAsFixed(2)} TL",
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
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
        onPressed: _showAddIncomeSheet,
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
