class Income {
  final int? id;
  final String title;
  final double amount;
  final String date; // Gelirin girildiği/klonlandığı tam tarih (YYYY-MM-DD)
  final String category; // Maaş, Kira, Burs, Harçlık, Yatırım, Freelance vb.
  final int
  accountId; // Gelirin ekleneceği hesabın ID'si (Ziraat, Nakit Cüzdan vb.)
  final int isRecurring; // 1 = Düzenli (Her ay), 0 = Tek seferlik gelir
  final int
  recurringDay; // Eğer düzenliyse her ayın hangi günü yatacak? (1 ile 31 arası)

  Income({
    this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    required this.accountId,
    required this.isRecurring,
    required this.recurringDay,
  });

  // Veritabanına kaydederken Map yapısına dönüştürme
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'date': date,
      'category': category,
      'accountId': accountId,
      'isRecurring': isRecurring,
      'recurringDay': recurringDay,
    };
  }

  // Veritabanından okurken Nesneye dönüştürme
  factory Income.fromMap(Map<String, dynamic> map) {
    return Income(
      id: map['id'],
      title: map['title'],
      amount: map['amount'],
      date: map['date'],
      category: map['category'],
      accountId: map['accountId'],
      isRecurring: map['isRecurring'],
      recurringDay: map['recurringDay'],
    );
  }
}
