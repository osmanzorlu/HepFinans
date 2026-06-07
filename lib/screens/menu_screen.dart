import 'package:flutter/material.dart';
import '../models/expense_model.dart';
import 'add_expense_screen.dart';

class MenuScreen extends StatefulWidget {
  final List<Expense> expenses;
  final double userLimit;
  final double totalExpense;
  final Function(Expense) onEdit;
  final Function(Expense) onDelete;
  final VoidCallback? onRefresh;

  const MenuScreen({
    super.key,
    required this.expenses,
    required this.userLimit,
    required this.totalExpense,
    required this.onEdit,
    required this.onDelete,
    this.onRefresh,
  });

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
        "Aralık",
      ];

      String day = parsedDate.day.toString();
      String month = months[parsedDate.month - 1];
      String year = parsedDate.year.toString();

      if (parsedDate.hour == 0 && parsedDate.minute == 0) {
        return "$day $month $year";
      }

      String hour = parsedDate.hour.toString().padLeft(2, '0');
      String minute = parsedDate.minute.toString().padLeft(2, '0');

      return "$day $month $year • $hour:$minute";
    } catch (e) {
      return dateStr;
    }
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
        return Colors.amber.shade700;
      case 'Fatura - Isınma':
        return Colors.orange.shade700;
      case 'Fatura - İnternet':
        return Colors.indigo;
      case 'Fatura - Su':
        return Colors.blue.shade600;
      case 'Fatura - Telefon':
        return Colors.teal;
      case 'Fatura - TV':
        return Colors.cyan.shade700;
      case 'Eğitim':
        return Colors.purple;
      case 'Eğlence':
        return Colors.pink;
      case 'Ev & Tadilat':
        return Colors.brown;
      case 'Evcil Hayvan':
        return Colors.green.shade700;
      case 'Giyim':
        return Colors.deepOrange;
      case 'Kira':
        return Colors.blueGrey;
      case 'Aidat':
        return Colors.grey.shade700;
      case 'Kişisel Bakım':
        return Colors.lightGreen.shade700;
      case 'Seyahat':
        return Colors.purpleAccent.shade700;
      case 'Ulaşım / Araba':
        return Colors.blueAccent.shade700;
      case 'Market':
        return Colors.orange.shade800;
      case 'Çocuk':
        return Colors.lime.shade800;
      default:
        return Colors.black45;
    }
  }

  Widget _buildCategoryChips() {
    if (widget.expenses.isEmpty) return const SizedBox.shrink();

    Map<String, double> categoryTotals = {};
    for (var expense in widget.expenses) {
      categoryTotals[expense.category] =
          (categoryTotals[expense.category] ?? 0) + expense.amount;
    }

    var sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: sortedCategories.length,
        itemBuilder: (context, index) {
          final entry = sortedCategories[index];
          final color = _getCategoryColor(entry.key);
          final isSelected =
              _searchQuery.toLowerCase() == entry.key.toLowerCase();

          return Container(
            margin: const EdgeInsets.only(right: 8, bottom: 4),
            child: FilterChip(
              avatar: Icon(
                _getCategoryIcon(entry.key),
                size: 14,
                color: isSelected ? Colors.white : color,
              ),
              selected: isSelected,
              selectedColor: color,
              checkmarkColor: Colors.white,
              backgroundColor: Colors
                  .grey.shade50, // İlk tasarımdaki hafif gri çip arka planı
              side: BorderSide(
                color: isSelected ? color : Colors.grey.shade200,
                width: 1,
              ),
              label: Text(
                "${entry.key}: ${entry.value.toStringAsFixed(0)} TL",
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
              onSelected: (selected) {
                setState(() {
                  _searchQuery = selected ? entry.key : "";
                  _searchController.text = _searchQuery;
                });
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildDashboardCard() {
    double remainingBudget = widget.userLimit - widget.totalExpense;
    double progress = 0.0;
    if (widget.userLimit > 0) {
      progress = (widget.totalExpense / widget.userLimit).clamp(0.0, 1.0);
    }

    bool isOverLimit =
        widget.userLimit > 0 && widget.totalExpense > widget.userLimit;
    Color progressColor =
        isOverLimit ? const Color(0xFFFF5252) : const Color(0xFF00E5FF);

    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              Colors.teal.shade800,
              Colors.green.shade900,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: const BoxDecoration(
                          color: Color(0x26FFFFFF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.insights_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        "Aylık Özet Durumu",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  if (_searchQuery.isNotEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(50, 30)),
                      onPressed: () => setState(() {
                        _searchQuery = "";
                        _searchController.clear();
                      }),
                      icon: const Icon(Icons.clear_all,
                          size: 16, color: Color(0xB3FFFFFF)),
                      label: const Text(
                        "Filtreyi Kaldır",
                        style: TextStyle(
                            fontSize: 12,
                            color: Color(0xB3FFFFFF),
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
              const Divider(height: 24, thickness: 0.8, color: Colors.white12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatusItem(
                    "Toplam Harcama",
                    "${widget.totalExpense.toStringAsFixed(2)} TL",
                    const Color(0xFFFFD180),
                  ),
                  _buildStatusItem(
                    "Kalan Bütçe",
                    widget.userLimit > 0
                        ? "${remainingBudget.toStringAsFixed(2)} TL"
                        : "Sınırsız",
                    isOverLimit ? const Color(0xFFFF8A80) : Colors.white,
                  ),
                ],
              ),
              if (widget.userLimit > 0) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Bütçe Kullanımı: %${(progress * 100).toStringAsFixed(0)}",
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xCCFFFFFF),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "Limit: ${widget.userLimit.toStringAsFixed(0)} TL",
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xB3FFFFFF),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 11,
                    backgroundColor: const Color(0x26000000),
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusItem(String title, String amount, Color amountColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0x99FFFFFF),
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          amount,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: amountColor,
          ),
        ),
      ],
    );
  }

  Widget _buildWarningCard(double total, double limit) {
    if (limit > 0 && total > limit) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.red.shade100, width: 1),
        ),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.red.shade700,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Aylık bütçe limitinizi ${(total - limit).toStringAsFixed(2)} TL aştınız!",
                style: TextStyle(
                  color: Colors.red.shade900,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.teal.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              size: 42,
              color: Colors.teal.shade700,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Harcama Bulunmuyor",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Yeni bir harcama ekleyerek başlayabilirsiniz.",
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Expense> sortedList = List.from(widget.expenses);

    sortedList.sort((a, b) {
      if (a.id != null && b.id != null) {
        return b.id!.compareTo(a.id!);
      }
      final timeA = DateTime.tryParse(a.date)?.millisecondsSinceEpoch ?? 0;
      final timeB = DateTime.tryParse(b.date)?.millisecondsSinceEpoch ?? 0;

      if (timeA != timeB) {
        return timeB.compareTo(timeA);
      }
      return 0;
    });

    final filteredExpenses = sortedList.where((expense) {
      final titleMatch =
          expense.title.toLowerCase().contains(_searchQuery.toLowerCase());
      final categoryMatch =
          expense.category.toLowerCase().contains(_searchQuery.toLowerCase());
      return titleMatch || categoryMatch;
    }).toList();

    final lastFiveExpenses = filteredExpenses.take(5).toList();

    return Scaffold(
      backgroundColor: Colors
          .white, // GERİ DÖNDÜRÜLEN NOKTA: Ana arka plan tekrar saf beyaz yapıldı
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.teal.shade700,
        elevation: 4,
        icon: const Icon(Icons.add_card_rounded, color: Colors.white, size: 20),
        label: const Text(
          "Gider Ekle",
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5),
        ),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddExpenseScreen()),
          ).then((value) {
            if (value == true) {
              widget.onRefresh?.call();
            }
          });
        },
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDashboardCard(),
            _buildWarningCard(widget.totalExpense, widget.userLimit),
            const SizedBox(height: 10),
            _buildCategoryChips(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87),
                decoration: InputDecoration(
                  hintText: "Harcama adı veya kategori ara...",
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: Colors.grey.shade400,
                    size: 22,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.cancel_rounded,
                              color: Colors.grey.shade400, size: 20),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = "";
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.grey
                      .shade50, // İlk tasarımdaki hafif gri arama kutusu içi
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide:
                        BorderSide(color: Colors.grey.shade200, width: 1),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide:
                        BorderSide(color: Colors.grey.shade100, width: 1),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide:
                        BorderSide(color: Colors.teal.shade500, width: 1.5),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: Text(
                "Son Harcamalar (En Yeni)",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Colors.grey.shade500,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            Expanded(
              child: lastFiveExpenses.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      itemCount: lastFiveExpenses.length,
                      itemBuilder: (context, index) {
                        final expense = lastFiveExpenses[index];
                        final catColor = _getCategoryColor(expense.category);

                        return Dismissible(
                          key: Key(expense.id?.toString() ?? index.toString()),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 22),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  "Sil",
                                  style: TextStyle(
                                      color: Colors.red.shade700,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14),
                                ),
                                const SizedBox(width: 8),
                                Icon(Icons.delete_sweep_rounded,
                                    color: Colors.red.shade700, size: 24),
                              ],
                            ),
                          ),
                          onDismissed: (direction) {
                            widget.onDelete(expense);
                            ScaffoldMessenger.of(context).clearSnackBars();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                duration: const Duration(seconds: 3),
                                backgroundColor: Colors.grey.shade900,
                                content: Text(
                                    "${expense.title} başarıyla silindi.",
                                    style:
                                        const TextStyle(color: Colors.white)),
                              ),
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.grey
                                  .shade50, // İlk tasarımdaki harcama listesi kart rengi
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: Colors.grey.shade100, width: 1),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 5),
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  // ignore: deprecated_member_use
                                  color: catColor.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _getCategoryIcon(expense.category),
                                  color: catColor,
                                  size: 22,
                                ),
                              ),
                              title: Text(
                                expense.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.black87),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _formatDate(expense.date),
                                  style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500),
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${expense.amount.toStringAsFixed(2)} TL',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: Colors.red.shade600,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.chevron_right_rounded,
                                      color: Colors.grey.shade400, size: 20),
                                ],
                              ),
                              onTap: () => widget.onEdit(expense),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
