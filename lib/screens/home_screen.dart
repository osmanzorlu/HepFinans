import 'package:flutter/material.dart';
import '../models/expense_model.dart';
import '../services/database_helper.dart';
import '../services/settings_service.dart';
import 'settings_screen.dart';
import 'package:hepfinans/screens/accounts_screen.dart';
import 'package:hepfinans/screens/income_screen.dart';
import 'package:hepfinans/screens/expense_screen.dart';
import 'package:hepfinans/screens/menu_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Expense> expenses = [];

  // Limit ve Toplam Değişkenleri
  double userLimit = 0;
  double totalExpense = 0;

  // Alt menü için aktif sayfa indeksini tutuyoruz
  int _currentIndex = 0;

  // Sayfa içeriklerini bağımsız sınıflardan çağırıyoruz
  List<Widget> _getPages() {
    return [
      // 1. Sekme: Menü Ekranı
      MenuScreen(
        expenses: expenses,
        userLimit: userLimit,
        totalExpense: totalExpense,
        onEdit: (expense) => _showEditDialog(expense),
        onDelete: (expense) async {
          await DatabaseHelper.instance.deleteExpense(expense.id!);
          _refreshExpenses();
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text("${expense.title} silindi")));
          }
        },
        onRefresh: _refreshExpenses,
      ),
      const AccountsScreen(), // 2. Sekme: Hesaplar Ekranı
      const IncomeScreen(), // 3. Sekme: Gelir Ekranı
      // 4. Sekme: Gider Ekranı (Hatalı iki satırı silip tek bir tane temiz yapı kurduk)
      ExpenseScreen(
        onExpenseAdded:
            _refreshExpenses, // Doğru yazım ve doğru fonksiyon referansı
      ),
    ];
  }

  void _showEditDialog(Expense expense) {
    final TextEditingController editController = TextEditingController(
      text: expense.amount.toString(),
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("${expense.title} Düzenle"),
        content: TextField(
          controller: editController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: "Yeni Tutar"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("İptal"),
          ),
          ElevatedButton(
            onPressed: () async {
              double? newAmount = double.tryParse(editController.text);
              if (newAmount != null) {
                final updatedExpense = Expense(
                  id: expense.id,
                  title: expense.title,
                  amount: newAmount,
                  category: expense.category,
                  date: expense.date,
                  accountId: expense.accountId,
                );
                await DatabaseHelper.instance.updateExpense(updatedExpense);
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
                _refreshExpenses(); // Listeyi tazele
              }
            },
            child: const Text("Güncelle"),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _refreshExpenses();
  }

  // Hem ilk açılışta hem de MenuScreen tetiklediğinde çalışan asenkron tazeleyici fonksiyon
  Future<void> _refreshExpenses() async {
    final data = await DatabaseHelper.instance.readAllExpenses();
    final limit = await SettingsService().getLimit();

    double total = 0;
    for (var e in data) {
      total += e.amount;
    }

    setState(() {
      expenses = data;
      userLimit = limit;
      totalExpense = total;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HepFinans'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
              if (result == true) {
                _refreshExpenses();
              }
            },
          ),
        ],
      ),
      // BODY KISMI: Seçilen alt menü indeksine göre ekran içeriğini getirir
      body: _getPages()[_currentIndex],

      // ALT MENÜ ÇUBUĞU
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index; // Menü geçişlerini sağlar
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green.shade700,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Menü'),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance),
            label: 'Hesaplar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            label: 'Gelir',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.remove_circle_outline),
            label: 'Gider',
          ),
        ],
      ),
    );
  }
}
