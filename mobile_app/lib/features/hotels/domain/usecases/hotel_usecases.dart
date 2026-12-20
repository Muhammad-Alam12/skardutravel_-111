import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/hotel.dart';
import '../repositories/hotels_repository.dart';

class GetHotels extends UseCase<List<Hotel>, HotelFilter> {
  const GetHotels(this._repo);
  final HotelsRepository _repo;
  @override
  Future<Result<List<Hotel>>> call(HotelFilter params) => _repo.getHotels(params);
}

class HotelDetailParams {
  final int id;
  final DateTime? checkIn;
  final DateTime? checkOut;
  const HotelDetailParams(this.id, {this.checkIn, this.checkOut});
}

class GetHotelDetail extends UseCase<Hotel, HotelDetailParams> {
  const GetHotelDetail(this._repo);
  final HotelsRepository _repo;
  @override
  Future<Result<Hotel>> call(HotelDetailParams params) =>
      _repo.getHotel(params.id, checkIn: params.checkIn, checkOut: params.checkOut);
}

class GetMyHotels extends UseCase<List<Hotel>, NoParams> {
  const GetMyHotels(this._repo);
  final HotelsRepository _repo;
  @override
  Future<Result<List<Hotel>>> call(NoParams params) => _repo.myHotels();
}

class CreateHotel extends UseCase<Hotel, Map<String, dynamic>> {
  const CreateHotel(this._repo);
  final HotelsRepository _repo;
  @override
  Future<Result<Hotel>> call(Map<String, dynamic> params) => _repo.createHotel(params);
}

class AddRoomParams {
  final int hotelId;
  final Map<String, dynamic> body;
  const AddRoomParams(this.hotelId, this.body);
}

class AddRoom extends UseCase<void, AddRoomParams> {
  const AddRoom(this._repo);
  final HotelsRepository _repo;
  @override
  Future<Result<void>> call(AddRoomParams params) => _repo.addRoom(params.hotelId, params.body);
}
