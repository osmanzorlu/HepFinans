class Expense {
  final int? id;
  final String title;
  final double amount;
  final String date; // Veritabanı ve Income modeliyle uyum için String yapıldı
  final String category;
  final int accountId; // Hangi hesaptan düşeceğini takip etmek için eklendi

  Expense({
    this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    required this.accountId,
  });

  // Veritabanına kaydetmek için Map yapısına dönüştürüyoruz
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'date': date,
      'category': category,
      'accountId': accountId, // Haritaya eklendi
    };
  }

  // Veritabanından gelen Map'i tekrar nesneye dönüştürüyoruz
  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: map['date'] as String,
      category: map['category'] as String,
      accountId: map['accountId'] as int, // Haritadan çekiliyor
    );
  }
}
