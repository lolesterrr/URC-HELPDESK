class TicketStatus {
  final int id;
  final String name;
  final String category; // open | paused | resolved
  final String color;
  final int order;

  TicketStatus({
    required this.id,
    required this.name,
    required this.category,
    required this.color,
    required this.order,
  });

  factory TicketStatus.fromJson(Map<String, dynamic> json) => TicketStatus(
        id: json['id'],
        name: json['name'],
        category: json['category'] ?? 'open',
        color: json['color'] ?? '#6B7280',
        order: json['order'] ?? 0,
      );
}

class TicketPriority {
  final int id;
  final String name;
  final int rank;
  final String color;

  TicketPriority({
    required this.id,
    required this.name,
    required this.rank,
    required this.color,
  });

  factory TicketPriority.fromJson(Map<String, dynamic> json) => TicketPriority(
        id: json['id'],
        name: json['name'],
        rank: json['rank'] ?? 0,
        color: json['color'] ?? '#6B7280',
      );
}

class TicketType {
  final int id;
  final String name;

  TicketType({required this.id, required this.name});

  factory TicketType.fromJson(Map<String, dynamic> json) =>
      TicketType(id: json['id'], name: json['name']);
}

class Team {
  final int id;
  final String name;
  final String description;
  final int memberCount;

  Team({
    required this.id,
    required this.name,
    required this.description,
    required this.memberCount,
  });

  factory Team.fromJson(Map<String, dynamic> json) => Team(
        id: json['id'],
        name: json['name'],
        description: json['description'] ?? '',
        memberCount: json['member_count'] ?? 0,
      );
}
