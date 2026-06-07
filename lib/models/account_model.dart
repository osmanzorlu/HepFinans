class Account {
  final int? id;
  final String name;
  final String type; // 'Nakit', 'Banka', 'Kredi Kartı', 'Yatırım'
  final double balance;
  final double? cardLimit; // Sadece Kredi Kartı türü için limit bilgisi

  Account({
    this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.cardLimit,
  });

  // Veritabanından gelen Map yapısını Account nesnesine çevirir
  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      balance: (map['balance'] as num).toDouble(),
      cardLimit: map['cardLimit'] != null
          ? (map['cardLimit'] as num).toDouble()
          : null,
    );
  }

  // Account nesnesini veritabanına kaydetmek için Map yapısına çevirir
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'balance': balance,
      'cardLimit': cardLimit,
    };
  }
}
