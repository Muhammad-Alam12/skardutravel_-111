import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/weather/direct_weather.dart';
import 'package:skardu_travel/features/extras/data/datasources/extras_remote_data_source.dart';
import 'package:skardu_travel/features/extras/data/repositories/extras_repository_impl.dart';
import 'package:skardu_travel/features/messaging/domain/entities/message.dart';
import 'package:skardu_travel/features/messaging/domain/repositories/messaging_repository.dart';
import 'package:skardu_travel/features/messaging/domain/usecases/messaging_usecases.dart';
import 'package:skardu_travel/features/messaging/presentation/controllers/chat_controller.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';

Map<String, dynamic> _wx(double t, {String source = 'x'}) => {
      'available': true,
      'source': source,
      'current': {'temperature_c': t, 'wind_kmh': 5, 'weather_code': 2, 'description': 'Partly cloudy'},
      'daily': [],
    };

class _MemStorage implements LocalStorage {
  final map = <String, dynamic>{};
  @override
  dynamic read(String key) => map[key];
  @override
  Future<void> write(String key, dynamic value) async => map[key] = value;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Direct extends DirectWeather {
  _Direct(this.answer);
  Map<String, dynamic>? answer;
  int calls = 0;
  @override
  Future<Map<String, dynamic>> weather(double lat, double lng) async {
    calls++;
    final a = answer;
    if (a == null) throw Exception('open-meteo down');
    return a;
  }
}

class _Remote implements ExtrasRemoteDataSource {
  _Remote(this.answer);
  Map<String, dynamic>? answer;
  int calls = 0;
  @override
  Future<Map<String, dynamic>> weather(double lat, double lng) async {
    calls++;
    final a = answer;
    if (a == null) throw Exception('api down');
    return a;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Api implements ApiClient {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Session implements SessionController {
  @override
  final user = Rxn();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Realtime implements RealtimeService {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Queue implements OfflineQueueService {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Chat implements MessagingRepository {
  final server = <ChatMessage>[];
  bool failSend = false;
  final sentRefs = <String>[];
  var _id = 100;
  @override
  Future<Result<List<ChatMessage>>> history(int bookingId) async => Ok(List.of(server));
  @override
  Future<Result<ChatMessage>> send(int bookingId, String body, {required int senderId, required String clientRef}) async {
    sentRefs.add(clientRef);
    if (failSend) return const Err(NetworkFailure());
    final m = ChatMessage(id: _id++, senderId: senderId, receiverId: 0, body: body, clientRef: clientRef,
        bookingId: bookingId, createdAt: DateTime.now());
    server.add(m);
    return Ok(m);
  }
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

ChatController _controller(_Chat repo) => ChatController(
    GetChatHistory(repo), SendChatMessage(repo), _Session(), _Realtime(), _Queue(), pollEvery: Duration.zero);

void main() {
  group('chat', () {
    tearDown(Get.reset);

    test('send shows the bubble, then the server copy without duplicates', () async {
      final repo = _Chat();
      final c = Get.put(_controller(repo));
      await Future<void>.delayed(Duration.zero);
      await c.send('  Salam, is pickup at 9?  ');
      expect(c.messages.length, 1);
      expect(c.messages.single.id, isNot(0));
      expect(c.messages.single.body, 'Salam, is pickup at 9?');
      await c.load(silent: true);
      expect(c.messages.length, 1);
    });

    test('a failed send is marked failed and retry reuses the same client ref', () async {
      final repo = _Chat()..failSend = true;
      final c = Get.put(_controller(repo));
      await Future<void>.delayed(Duration.zero);
      await c.send('hello');
      expect(c.messages.single.failed, isTrue);
      repo.failSend = false;
      await c.retry(c.messages.single);
      expect(c.messages.length, 1);
      expect(c.messages.single.failed, isFalse);
      expect(repo.sentRefs.toSet().length, 1);
    });

    test('empty messages are not sent', () async {
      final repo = _Chat();
      final c = Get.put(_controller(repo));
      await c.send('   ');
      expect(repo.sentRefs, isEmpty);
      expect(c.messages, isEmpty);
    });
  });

  group('weather fallback', () {
    test('uses Open-Meteo on the phone first and never calls the API', () async {
      final d = _Direct(_wx(-5)), r = _Remote(_wx(10)), s = _MemStorage();
      final res = await ExtrasRepositoryImpl(r, _Api(), s, direct: d).weather(35.3, 75.6);
      expect(res, isA<Ok>());
      expect((res as Ok).data.current.temperatureC, -5);
      expect(r.calls, 0);
      expect(s.map.keys.single, startsWith('cache_weather_'));
    });

    test('falls back to the API when Open-Meteo fails', () async {
      final d = _Direct(null), r = _Remote(_wx(3, source: 'met-norway'));
      final res = await ExtrasRepositoryImpl(r, _Api(), _MemStorage(), direct: d).weather(35.3, 75.6);
      expect((res as Ok).data.current.temperatureC, 3);
      expect(d.calls, 1);
      expect(r.calls, 1);
    });

    test('falls back to the saved copy (stale) when both fail', () async {
      final s = _MemStorage();
      final repo = ExtrasRepositoryImpl(_Remote(null), _Api(), s, direct: _Direct(_wx(1)));
      await repo.weather(35.3, 75.6);
      final offline = ExtrasRepositoryImpl(_Remote(null), _Api(), s, direct: _Direct(null));
      final res = await offline.weather(35.3, 75.6);
      final w = (res as Ok).data;
      expect(w.stale, isTrue);
      expect(w.current.temperatureC, 1);
    });

    test('API "unavailable" answer is not shown as weather; with no cache the user sees tap to retry', () async {
      final res = await ExtrasRepositoryImpl(_Remote({'available': false}), _Api(), _MemStorage(), direct: _Direct(null))
          .weather(35.3, 75.6);
      expect(res, isA<Err>());
      expect((res as Err).failure.message, ExtrasRepositoryImpl.weatherUnavailableMessage);
    });
  });
}
