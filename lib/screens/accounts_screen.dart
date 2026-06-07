import 'package:flutter/material.dart';
import '../models/account_model.dart';
import '../services/database_helper.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  List<Account> _accounts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshAccounts();
  }

  Future<void> _refreshAccounts() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getAccounts();
    setState(() {
      _accounts = data;
      _isLoading = false;
    });
  }

  Future<void> _addAccount(
    String name,
    String type,
    double balance,
    double? limit,
  ) async {
    final newAccount = Account(
      name: name,
      type: type,
      balance: balance,
      cardLimit: limit,
    );
    await DatabaseHelper.instance.insertAccount(newAccount);
    _refreshAccounts();
  }

  Future<void> _quickUpdateBalance(int id, double newBalance) async {
    final account = _accounts.firstWhere((a) => a.id == id);
    final updated = Account(
      id: account.id,
      name: account.name,
      type: account.type,
      balance: newBalance,
      cardLimit: account.cardLimit,
    );
    await DatabaseHelper.instance.updateAccount(updated);
    _refreshAccounts();
  }

  Future<void> _executeTransfer(int fromId, int toId, double amount) async {
    final success = await DatabaseHelper.instance.transferMoney(
      fromId,
      toId,
      amount,
    );
    if (success) {
      _refreshAccounts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transfer başarıyla gerçekleştirildi!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _deleteAccount(int id) async {
    await DatabaseHelper.instance.deleteAccount(id);
    _refreshAccounts();
  }

  double get _totalAssets {
    return _accounts
        .where((a) => a.type != 'Kredi Kartı')
        .fold(0.0, (sum, item) => sum + item.balance);
  }

  double get _totalDebts {
    return _accounts
        .where((a) => a.type == 'Kredi Kartı')
        .fold(0.0, (sum, item) => sum + item.balance);
  }

  double get _netWorth => _totalAssets - _totalDebts;

  IconData _getAccountIcon(String type) {
    switch (type) {
      case 'Nakit':
        return Icons.wallet;
      case 'Banka':
        return Icons.account_balance;
      case 'Kredi Kartı':
        return Icons.credit_card;
      case 'Yatırım':
        return Icons.trending_up;
      default:
        return Icons.account_balance_wallet;
    }
  }

  Color _getAccountColor(String type) {
    switch (type) {
      case 'Nakit':
        return Colors.green.shade600;
      case 'Banka':
        return Colors.blue.shade600;
      case 'Kredi Kartı':
        return Colors.red.shade600;
      case 'Yatırım':
        return Colors.purple.shade600;
      default:
        return Colors.grey;
    }
  }

  // Üst Finansal Özet Kartı
  Widget _buildSummaryCard() {
    return Card(
      elevation: 5,
      margin: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              Colors.blueGrey.shade900,
              Colors.blueGrey.shade800,
              Colors.grey.shade900,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Text(
              "Toplam Net Varlık",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "${_netWorth.toStringAsFixed(2)} TL",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(color: Colors.white12, thickness: 1),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSummaryItem(
                  "Aktif Varlık",
                  "${_totalAssets.toStringAsFixed(2)} TL",
                  Colors.greenAccent,
                ),
                Container(width: 1, height: 30, color: Colors.white12),
                _buildSummaryItem(
                  "Kart Borçları",
                  "${_totalDebts.toStringAsFixed(2)} TL",
                  Colors.redAccent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String title, String amount, Color color) {
    return Column(
      crossAxisAlignment: title == "Aktif Varlık"
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          amount,
          style: TextStyle(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // Hızlı Bakiye Güncelleme Penceresi
  void _showQuickUpdateDialog(Account account) {
    final controller = TextEditingController(text: account.balance.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("${account.name} Bakiyesi"),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: "Yeni Tutar (TL)",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("İptal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueGrey.shade800,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final val = double.tryParse(controller.text) ?? account.balance;
              _quickUpdateBalance(account.id!, val);
              Navigator.pop(context);
            },
            child: const Text("Güncelle"),
          ),
        ],
      ),
    );
  }

  // Hesaplar Arası Transfer (Virman) Penceresi
  void _showTransferDialog() {
    if (_accounts.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transfer için en az 2 hesabınız olmalı!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Account fromAccount = _accounts.first;
    Account toAccount = _accounts.firstWhere((a) => a.id != fromAccount.id);
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.swap_horiz, color: Colors.blue),
              SizedBox(width: 8),
              Text("Hesaplar Arası Transfer"),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Account>(
                initialValue: fromAccount,
                decoration: const InputDecoration(labelText: "Kaynak Hesap"),
                items: _accounts
                    .map((a) => DropdownMenuItem(value: a, child: Text(a.name)))
                    .toList(),
                onChanged: (val) {
                  setDialogState(() {
                    fromAccount = val!;
                    if (fromAccount.id == toAccount.id) {
                      toAccount = _accounts.firstWhere(
                        (a) => a.id != fromAccount.id,
                      );
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Account>(
                initialValue: toAccount,
                decoration: const InputDecoration(labelText: "Hedef Hesap"),
                items: _accounts
                    .where((a) => a.id != fromAccount.id)
                    .map((a) => DropdownMenuItem(value: a, child: Text(a.name)))
                    .toList(),
                onChanged: (val) => setDialogState(() => toAccount = val!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: "Transfer Tutarı (TL)",
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("İptal"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueGrey.shade800,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final amt = double.tryParse(amountController.text) ?? 0.0;
                if (amt > 0) {
                  _executeTransfer(fromAccount.id!, toAccount.id!, amt);
                  Navigator.pop(context);
                }
              },
              child: const Text("Transferi Onayla"),
            ),
          ],
        ),
      ),
    );
  }

  // Yeni Hesap Ekleme Formu
  void _showAddAccountSheet() {
    final nameController = TextEditingController();
    final balanceController = TextEditingController();
    final limitController = TextEditingController();
    String selectedType = 'Nakit';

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
                      "Yeni Hesap Ekle",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: "Hesap Adı",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: InputDecoration(
                        labelText: "Hesap Türü",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: ['Nakit', 'Banka', 'Kredi Kartı', 'Yatırım']
                          .map(
                            (t) => DropdownMenuItem(value: t, child: Text(t)),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setSheetState(() => selectedType = value!),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: balanceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: selectedType == 'Kredi Kartı'
                            ? "Güncel Kart Borcu (TL)"
                            : "Mevcut Bakiye (TL)",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    if (selectedType == 'Kredi Kartı') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: limitController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: "Kart Toplam Limiti (TL)",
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
                          backgroundColor: Colors.blueGrey.shade800,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          if (nameController.text.isNotEmpty &&
                              balanceController.text.isNotEmpty) {
                            _addAccount(
                              nameController.text,
                              selectedType,
                              double.tryParse(balanceController.text) ?? 0.0,
                              double.tryParse(limitController.text),
                            );
                            Navigator.pop(context);
                          }
                        },
                        child: const Text(
                          "Hesabı Kaydet",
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

                // Aksiyon çubuğu (Hızlı transfer ve İstatistik)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Hesaplarım ve Varlıklarım",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _showTransferDialog,
                        icon: const Icon(Icons.swap_horiz, size: 18),
                        label: const Text(
                          "Hızlı Transfer",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: _accounts.isEmpty
                      ? const Center(
                          child: Text("Henüz bir hesap eklemediniz."),
                        )
                      : ListView.builder(
                          itemCount: _accounts.length + 1,
                          itemBuilder: (context, index) {
                            if (index == _accounts.length) {
                              return const SizedBox(
                                height: 80,
                              ); // FAB'ın yüksekliği kadar güvenli alan
                            }
                            final account = _accounts[index];
                            final color = _getAccountColor(account.type);
                            final icon = _getAccountIcon(account.type);

                            // İlerleme yüzdesi hesaplama (Progress Bar)
                            double progress = 0.0;
                            if (account.type == 'Kredi Kartı' &&
                                account.cardLimit != null &&
                                account.cardLimit! > 0) {
                              progress = (account.balance / account.cardLimit!)
                                  .clamp(0.0, 1.0); // Borç / Limit oranı
                            } else if (_totalAssets > 0) {
                              progress = (account.balance / _totalAssets).clamp(
                                0.0,
                                1.0,
                              ); // Hesabın toplam varlıktaki payı
                            }

                            return Dismissible(
                              key: Key(account.id.toString()),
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
                                  _deleteAccount(account.id!),
                              child: Card(
                                elevation: 2,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 4,
                                  ),
                                  child: Column(
                                    children: [
                                      ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor: color.withValues(
                                            alpha: 0.12,
                                          ),
                                          child: Icon(icon, color: color),
                                        ),
                                        title: Text(
                                          account.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        subtitle: Text(
                                          account.type,
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  "${account.balance.toStringAsFixed(2)} TL",
                                                  style: TextStyle(
                                                    color:
                                                        account.type ==
                                                            'Kredi Kartı'
                                                        ? Colors.redAccent
                                                        : Colors.black87,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                  ),
                                                ),
                                                if (account.type ==
                                                        'Kredi Kartı' &&
                                                    account.cardLimit != null)
                                                  Text(
                                                    "Limit: ${account.cardLimit!.toStringAsFixed(0)} TL",
                                                    style: TextStyle(
                                                      color:
                                                          Colors.grey.shade500,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(width: 4),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.edit_note,
                                                color: Colors.blueGrey,
                                              ),
                                              onPressed: () =>
                                                  _showQuickUpdateDialog(
                                                    account,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Tamamlayıcı Çizgi & Progress Bar Alanı
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 4,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: progress,
                                                minHeight: 5,
                                                backgroundColor:
                                                    Colors.grey.shade100,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(
                                                      color.withValues(
                                                        alpha: 0.7,
                                                      ),
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: Text(
                                                account.type == 'Kredi Kartı'
                                                    ? "Limit Kullanımı: %${(progress * 100).toStringAsFixed(0)}"
                                                    : "Toplam Varlık Payı: %${(progress * 100).toStringAsFixed(0)}",
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.grey.shade500,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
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
        onPressed: _showAddAccountSheet,
        backgroundColor: Colors.blueGrey.shade800,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
