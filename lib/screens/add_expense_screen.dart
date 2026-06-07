import 'package:flutter/material.dart';
import '../models/expense_model.dart';
import '../models/account_model.dart';
import '../services/database_helper.dart';
import 'package:flutter/services.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  // İlk varsayılan kategori listemizden geçerli bir değer seçildi
  String _selectedCategory = 'Market';

  List<Account> _accounts = [];
  int? _selectedAccountId;
  bool _isLoading = true;

  // Yeni zenginleştirilmiş tüm gider kategorilerimiz
  final List<String> _categories = [
    'Fatura - Elektrik',
    'Fatura - Isınma',
    'Fatura - İnternet',
    'Fatura - Su',
    'Fatura - Telefon',
    'Fatura - TV',
    'Eğitim',
    'Eğlence',
    'Ev & Tadilat',
    'Evcil Hayvan',
    'Giyim',
    'Kira',
    'Aidat',
    'Kişisel Bakım',
    'Seyahat',
    'Ulaşım / Araba',
    'Market',
    'Çocuk',
  ];

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final accountData = await DatabaseHelper.instance.getAccounts();
    setState(() {
      _accounts = accountData;
      if (_accounts.isNotEmpty) {
        _selectedAccountId = _accounts.first.id;
      }
      _isLoading = false;
    });
  }

  void _saveExpense() async {
    final title = _titleController.text;
    final amount = double.tryParse(_amountController.text) ?? 0;

    if (title.isEmpty || amount <= 0 || _selectedAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lütfen tüm alanları doğru doldurun and bir hesap seçin!',
          ),
        ),
      );
      return;
    }

    final now = DateTime.now();
    final dateStr =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    final newExpense = Expense(
      title: title,
      amount: amount,
      date: dateStr,
      category: _selectedCategory,
      accountId: _selectedAccountId!,
    );

    // Veritabanına harcamayı kaydet
    await DatabaseHelper.instance.createExpense(newExpense);

    // DÜZELTME: Asenkron işlem sonrası ekranın hala açık olup olmadığını kontrol ediyoruz
    if (!mounted) return;

    // DÜZELTME: Arkadaki ekrana true fırlatarak sayfayı en kararlı şekilde kapatıyoruz
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Harcama Ekle')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Harcama Başlığı',
                    ),
                  ),
                  TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: const InputDecoration(labelText: 'Miktar (TL)'),
                  ),
                  const SizedBox(height: 12),

                  // KATEGORİ SEÇİMİ
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: _categories.map((String cat) {
                      return DropdownMenuItem(value: cat, child: Text(cat));
                    }).toList(),
                    onChanged: (val) =>
                        setState(() => _selectedCategory = val!),
                  ),
                  const SizedBox(height: 12),

                  // HESAP SEÇİMİ
                  DropdownButtonFormField<int>(
                    initialValue: _selectedAccountId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Ödenen Hesap',
                    ),
                    items: _accounts.map((Account acc) {
                      return DropdownMenuItem<int>(
                        value: acc.id,
                        child: Text(acc.name),
                      );
                    }).toList(),
                    onChanged: (val) =>
                        setState(() => _selectedAccountId = val!),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _saveExpense,
                    child: const Text('Kaydet'),
                  ),
                ],
              ),
            ),
    );
  }
}
