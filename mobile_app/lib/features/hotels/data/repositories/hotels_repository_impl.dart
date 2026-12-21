import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/hotel.dart';
import '../../domain/entities/room_day.dart';
import '../../domain/repositories/hotels_repository.dart';
import '../datasources/hotels_remote_data_source.dart';
import '../models/hotel_model.dart';

class HotelsRepositoryImpl implements HotelsRepository {
  HotelsRepositoryImpl(this._remote, this._storage);
  final HotelsRemoteDataSource _remote;
  final LocalStorage _storage;

  List<HotelModel> _cached() => asMapList(_storage.syncData['hotels']).map(HotelModel.fromJson).toList();

  @override
  Future<Result<List<Hotel>>> getHotels(HotelFilter filter) => guard(() async {
        try {
          final list = await _remote.getHotels(filter.toQuery());
          return filter.featuredOnly ? list.where((h) => h.isFeatured).toList() : list;
        } on NetworkException {
          if (filter.offset > 0) return const <Hotel>[]; // the offline copy is served whole on page 1
          final q = filter.q?.toLowerCase() ?? '';
          final list = _cached()
              .where((h) => q.isEmpty || h.name.toLowerCase().contains(q) || (h.city ?? '').toLowerCase().contains(q))
              .where((h) => !filter.featuredOnly || h.isFeatured)
              .toList();
          if (list.isEmpty) rethrow;
          return list;
        }
      });

  @override
  Future<Result<Hotel>> getHotel(int id, {DateTime? checkIn, DateTime? checkOut}) => guard(() async {
        try {
          return await _remote.getHotel(id, {
            'check_in': checkIn == null ? null : Fmt.apiDate(checkIn),
            'check_out': checkOut == null ? null : Fmt.apiDate(checkOut),
          });
        } on NetworkException {
          return _cached().firstWhere((h) => h.id == id, orElse: () => throw const NetworkException());
        }
      });

  @override
  Future<Result<List<Hotel>>> myHotels() => guard(_remote.myHotels);

  @override
  Future<Result<Hotel>> createHotel(Map<String, dynamic> body) => guard(() => _remote.createHotel(body));

  @override
  Future<Result<Hotel>> updateHotel(int id, Map<String, dynamic> body) => guard(() => _remote.updateHotel(id, body));

  @override
  Future<Result<void>> addRoom(int hotelId, Map<String, dynamic> body) => guard(() => _remote.addRoom(hotelId, body));

  @override
  Future<Result<void>> updateRoom(int roomId, Map<String, dynamic> body) => guard(() => _remote.updateRoom(roomId, body));

  @override
  Future<Result<void>> deleteRoom(int roomId) => guard(() => _remote.deleteRoom(roomId));

  @override
  Future<Result<void>> blockRoom(int roomId, List<DateTime> days, int count) =>
      guard(() => _remote.blockRoom(roomId, {'days': days.map(Fmt.apiDate).toList(), 'count': count}));

  @override
  Future<Result<List<RoomDay>>> roomCalendar(int roomId, DateTime start, int days) => guard(() async =>
      (await _remote.roomCalendar(roomId, Fmt.apiDate(start), days.clamp(1, 90))).map(RoomDay.fromJson).toList());
}
