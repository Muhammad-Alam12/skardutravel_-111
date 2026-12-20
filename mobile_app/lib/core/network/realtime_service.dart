import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../storage/local_storage.dart';
import 'api_client.dart';

/// Single websocket to `ws://HOST/ws?token=JWT`.
/// Server pushes {type: message|notification|driver_location, ...}.
class RealtimeService extends GetxService {
  RealtimeService(this._storage);

  final LocalStorage _storage;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _retry;
  bool _wanted = false;
  int _attempt = 0;

  final connected = false.obs;
  final _events = StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get events => _events.stream;
  Stream<Map<String, dynamic>> ofType(String type) => events.where((e) => e['type'] == type);

  void connect() {
    _wanted = true;
    final token = _storage.token;
    if (token == null || _channel != null) return;
    try {
      final uri = Uri.parse('${ApiConfig.wsUrl}?token=${Uri.encodeQueryComponent(token)}');
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      channel.ready.then((_) {
        connected.value = true;
        _attempt = 0;
      }).catchError((Object _) => _onDone());
      _sub = channel.stream.listen(
        (raw) {
          try {
            final decoded = jsonDecode(raw.toString());
            if (decoded is Map) _events.add(Map<String, dynamic>.from(decoded));
          } catch (_) {}
        },
        onDone: _onDone,
        onError: (Object _) => _onDone(),
        cancelOnError: true,
      );
    } catch (_) {
      _onDone();
    }
  }

  void _onDone() {
    connected.value = false;
    _sub?.cancel();
    _sub = null;
    _channel = null;
    if (!_wanted) return;
    _retry?.cancel();
    _attempt = (_attempt + 1).clamp(1, 6);
    _retry = Timer(Duration(seconds: 2 * _attempt * _attempt), connect);
  }

  void send(Map<String, dynamic> payload) {
    final ch = _channel;
    if (ch == null) return;
    try {
      ch.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  /// Driver live location for a ride booking.
  void sendLocation({required double lat, required double lng, int? bookingId}) =>
      send({'type': 'location', 'lat': lat, 'lng': lng, 'booking_id': bookingId});

  void disconnect() {
    _wanted = false;
    _retry?.cancel();
    _sub?.cancel();
    _sub = null;
    _channel?.sink.close();
    _channel = null;
    connected.value = false;
  }

  @override
  void onClose() {
    disconnect();
    _events.close();
    super.onClose();
  }
}
