class TripPlanItem {
  final int id;
  final int day;
  final String? time;
  final String title;
  final int? placeId;
  final int? hotelId;
  final String? notes;
  const TripPlanItem({required this.id, required this.day, required this.title, this.time, this.placeId, this.hotelId, this.notes});
}

class TripMemberInfo {
  final int userId;
  final String name;
  const TripMemberInfo(this.userId, this.name);
}

class TripExpense {
  final int id;
  final String title;
  final double amount;
  final int paidByUserId;
  const TripExpense({required this.id, required this.title, required this.amount, required this.paidByUserId});
}

/// A trip in the planner (GET /trips). Shared with members for group trips.
class PlannedTrip {
  final int id;
  final int ownerId;
  final String title;
  final DateTime? startDate;
  final DateTime? endDate;
  final int people;
  final String? notes;
  final List<TripPlanItem> items;
  final List<TripMemberInfo> members;
  final List<TripExpense> expenses;

  const PlannedTrip({
    required this.id,
    required this.ownerId,
    required this.title,
    this.startDate,
    this.endDate,
    this.people = 1,
    this.notes,
    this.items = const [],
    this.members = const [],
    this.expenses = const [],
  });

  double get totalSpent => expenses.fold(0, (s, e) => s + e.amount);

  /// Items grouped by day number, days in order.
  Map<int, List<TripPlanItem>> get byDay {
    final out = <int, List<TripPlanItem>>{};
    for (final i in items) {
      out.putIfAbsent(i.day, () => []).add(i);
    }
    return Map.fromEntries(out.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));
  }

  String memberName(int userId) =>
      members.firstWhere((m) => m.userId == userId, orElse: () => TripMemberInfo(userId, 'Member #$userId')).name;
}

class SplitBalance {
  final int userId;
  final String name;
  final double balance; // >0: others owe them, <0: they owe
  const SplitBalance(this.userId, this.name, this.balance);
}

class TripSplit {
  final double total;
  final double perPerson;
  final List<SplitBalance> balances;
  const TripSplit({this.total = 0, this.perPerson = 0, this.balances = const []});
}
