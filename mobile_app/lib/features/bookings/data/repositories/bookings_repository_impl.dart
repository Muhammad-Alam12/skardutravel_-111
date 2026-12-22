import 'dart:io';

import 'package:get/get.dart';
import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/network/network_info.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/booking.dart';
import '../../domain/entities/problem_report.dart';
import '../../domain/repositories/bookings_repository.dart';
import '../datasources/bookings_remote_data_source.dart';
import '../models/booking_model.dart';

class BookingsRepositoryImpl implements BookingsRepository {
  BookingsRepositoryImpl(this._remote, this._api, this._network, this._queue);
  final BookingsRemoteDataSource _remote;
  final ApiClient _api;
  final NetworkInfo _network;
  final OfflineQueueService _queue;

  Future<Booking> _enqueue(CreateBookingParams p) async {
    final payload = p.toJson()..['_title'] = p.title;
    await _queue.enqueue(QueueKind.booking, payload, path: '/bookings');
    return BookingModel.queued(payload, p.title);
  }

  @override
  Future<Result<Booking>> create(CreateBookingParams params) => guard(() async {
        if (!await _network.isConnected) return _enqueue(params);
        try {
          return await _remote.create(params.toJson());
        } on NetworkException {
          return _enqueue(params);
        }
      });

  List<Booking> _queuedBookings() => _queue
      .itemsOf(QueueKind.booking)
      .map((e) {
        final payload = asMap(e['payload']);
        return BookingModel.queued(payload, asString(payload['_title'], 'Booking (waiting for signal)'));
      })
      .toList();

  @override
  Future<Result<List<Booking>>> mine() => guard(() async {
        // keep a copy on the phone so tickets and QR codes open with no signal
        final storage = Get.isRegistered<LocalStorage>() ? Get.find<LocalStorage>() : null;
        List<Booking> server;
        try {
          final raw = asMapList(await _api.get('/bookings/mine'));
          await storage?.write(_kMine, raw);
          server = raw.map(BookingModel.fromJson).toList();
        } on NetworkException {
          final cached = asMapList(storage?.read(_kMine));
          if (cached.isEmpty) rethrow;
          server = cached.map(BookingModel.fromJson).toList();
        }
        return [..._queuedBookings(), ...server];
      });

  static const _kMine = 'cache_my_bookings';

  @override
  Future<Result<List<Booking>>> partner() => guard(_remote.partner);

  @override
  Future<Result<Booking>> get(int id) => guard(() => _remote.get(id));

  @override
  Future<Result<Booking>> cancel(int id) => guard(() => _remote.action(id, 'cancel'));

  @override
  Future<Result<Booking>> confirm(int id) => guard(() => _remote.action(id, 'confirm'));

  @override
  Future<Result<Booking>> reject(int id) => guard(() => _remote.action(id, 'reject'));

  @override
  Future<Result<Booking>> complete(int id) => guard(() => _remote.action(id, 'complete'));

  @override
  Future<Result<Booking>> markPaid(int id) => guard(() => _remote.action(id, 'mark-paid'));

  @override
  Future<Result<Booking>> checkIn(String code) => guard(() => _remote.checkIn(code.trim()));

  @override
  Future<Result<Booking>> uploadPaymentProof(int id, File image) => guard(() async {
        final url = await _api.upload(image);
        return _remote.paymentProof(id, url);
      });

  @override
  Future<Result<Promo>> promo(String code) => guard(() => _remote.promo(code.trim()));

  @override
  Future<Result<ProblemReport>> reportProblem(int bookingId, String reason) =>
      guard(() async => ProblemReport.fromJson(await _remote.openDispute(bookingId, reason)));

  @override
  Future<Result<List<ProblemReport>>> problemReports(int bookingId) =>
      guard(() async => (await _remote.disputes(bookingId)).map(ProblemReport.fromJson).toList());
}
