import 'package:get/get.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/hotels/domain/entities/room_day.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';

/// Host availability calendar for one room type: a month at a time; tap days, then block or reopen them.
class RoomCalendarController extends GetxController {
  RoomCalendarController(this._repo, this.room, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  final HotelsRepository _repo;
  final Room room;
  final DateTime Function() _clock;

  /// First day of the month on screen.
  final month = DateTime(2000).obs;
  final days = <DateTime, RoomDay>{}.obs;
  final selected = <DateTime>{}.obs;
  final loading = false.obs;
  final saving = false.obs;
  final error = RxnString();

  DateTime get today {
    final n = _clock();
    return DateTime(n.year, n.month, n.day);
  }

  DateTime get firstMonth => DateTime(today.year, today.month);
  /// The host can plan up to a year ahead.
  DateTime get lastMonth => DateTime(today.year + 1, today.month);
  bool get canGoBack => month.value.isAfter(firstMonth);
  bool get canGoForward => month.value.isBefore(lastMonth);

  static int daysIn(DateTime month) => DateTime(month.year, month.month + 1, 0).day;

  bool isPast(DateTime d) => d.isBefore(today);

  @override
  void onInit() {
    super.onInit();
    month.value = firstMonth;
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final m = month.value;
    final r = await _repo.roomCalendar(room.id, m, daysIn(m));
    loading.value = false;
    r.fold((f) => error.value = f.message, (list) {
      if (month.value != m) return; // user already moved on
      days.assignAll({for (final d in list) d.day: d});
    });
  }

  void changeMonth(int delta) {
    final next = DateTime(month.value.year, month.value.month + delta);
    if (next.isBefore(firstMonth) || next.isAfter(lastMonth)) return;
    month.value = next;
    selected.clear();
    days.clear();
    load();
  }

  void toggle(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    if (isPast(d)) return;
    if (!selected.remove(d)) selected.add(d);
  }

  void clearSelection() => selected.clear();

  /// Blocks [count] rooms (default: all of them) on every selected day.
  Future<bool> blockSelected([int? count]) => _apply(count ?? room.quantity, 'Blocked');

  /// Removes the blocks on the selected days.
  Future<bool> unblockSelected() => _apply(0, 'Reopened');

  Future<bool> _apply(int count, String verb) async {
    if (selected.isEmpty) return false;
    final list = selected.toList()..sort();
    saving.value = true;
    final r = await _repo.blockRoom(room.id, list, count);
    saving.value = false;
    final failure = r.failureOrNull;
    if (failure != null) {
      Snack.error(failure.message);
      return false;
    }
    Snack.ok('$verb ${list.length} day(s)');
    selected.clear();
    await load();
    return true;
  }
}
