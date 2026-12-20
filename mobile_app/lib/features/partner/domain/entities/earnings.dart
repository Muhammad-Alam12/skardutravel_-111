class MonthlyEarning {
  final String month; // yyyy-MM
  final double net;
  const MonthlyEarning(this.month, this.net);
}

/// GET /partner/earnings
class Earnings {
  final int totalBookings;
  final double gross;
  final double commission;
  final double net;
  final List<MonthlyEarning> byMonth;
  const Earnings({this.totalBookings = 0, this.gross = 0, this.commission = 0, this.net = 0, this.byMonth = const []});
}
