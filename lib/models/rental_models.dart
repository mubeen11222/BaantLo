class RentalCategory {
  final String id;
  final String name;
  final String emoji;

  const RentalCategory({
    required this.id,
    required this.name,
    required this.emoji,
  });
}

class RentalItem {
  final String id;
  final String title;
  final String category;
  final int price;
  final double distance;
  final String sector;
  final double rating;
  final String owner;
  final String whatsapp;
  final String responseTime;
  final String condition;
  final String description;
  final String emoji;
  final double mapX;
  final double mapY;
  final bool isMine;

  const RentalItem({
    required this.id,
    required this.title,
    required this.category,
    required this.price,
    required this.distance,
    required this.sector,
    required this.rating,
    required this.owner,
    required this.whatsapp,
    required this.responseTime,
    required this.condition,
    required this.description,
    required this.emoji,
    required this.mapX,
    required this.mapY,
    required this.isMine,
  });

  String get ownerInitials {
    final parts = owner.trim().split(RegExp(r'\s+'));
    final letters = parts.where((p) => p.isNotEmpty).map((p) => p[0]).join();
    return letters.length >= 2
        ? letters.substring(0, 2).toUpperCase()
        : letters.toUpperCase();
  }
}

class ChatMessage {
  final bool isMe;
  final String text;
  final String time;

  const ChatMessage({
    required this.isMe,
    required this.text,
    required this.time,
  });
}

class ChatThread {
  final String id;
  final String itemId;
  final String itemTitle;
  final String contactName;
  final String whatsapp;
  int unread;
  String time;
  final List<ChatMessage> messages;

  ChatThread({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    required this.contactName,
    required this.whatsapp,
    required this.unread,
    required this.time,
    required this.messages,
  });

  String get contactInitials {
    final parts = contactName.trim().split(RegExp(r'\s+'));
    final letters = parts.where((p) => p.isNotEmpty).map((p) => p[0]).join();
    return letters.length >= 2
        ? letters.substring(0, 2).toUpperCase()
        : letters.toUpperCase();
  }
}

class ActiveRental {
  final String id;
  final String itemId;
  final String title;
  final int days;
  final int total;
  final String status;
  final String owner;
  final String emoji;

  const ActiveRental({
    required this.id,
    required this.itemId,
    required this.title,
    required this.days,
    required this.total,
    required this.status,
    required this.owner,
    required this.emoji,
  });
}

String formatPKR(int amount) {
  final str = amount.toString();
  final buffer = StringBuffer();
  for (int i = 0; i < str.length; i++) {
    final remaining = str.length - i;
    if (i > 0 && remaining % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(str[i]);
  }
  return 'Rs ${buffer.toString()}';
}
