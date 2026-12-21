import 'package:get/get.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/tours/domain/entities/tour.dart';

/// What the shared hotel form needs. Implemented by the host's controller and by the admin panel,
/// so one form serves both.
abstract class HotelEditor {
  RxBool get saving;
  bool get isAdmin;
  Future<String?> uploadPhoto();
  Future<bool> saveHotel(Map<String, dynamic> body, {int? id});
}

/// What the shared tour form needs (guide's controller or the admin panel).
abstract class TourEditor {
  RxBool get saving;
  RxList<Trek> get treks;
  bool get isAdmin;
  Future<bool> save(Map<String, dynamic> body, {int? id});
}

/// Route argument used by the admin panel to open the shared hotel / tour forms.
class AdminFormArgs<T> {
  final T? item;
  const AdminFormArgs([this.item]);
}

/// Tag under which the admin panel registers its [HotelEditor] / [TourEditor].
const adminEditorTag = 'admin';

/// Hotel from the form route argument: a [Hotel] (host) or [AdminFormArgs] (admin).
Hotel? hotelFromArgs(Object? a) => a is Hotel ? a : (a is AdminFormArgs<Hotel> ? a.item : null);
Tour? tourFromArgs(Object? a) => a is Tour ? a : (a is AdminFormArgs<Tour> ? a.item : null);
bool isAdminArgs(Object? a) => a is AdminFormArgs;
