import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/realtime_event.dart';

typedef WebSocketChannelFactory = WebSocketChannel Function(Uri uri);

/// Manages the real-time WebSocket connection to ClientVelo Engine (`/ws`).
class WebSocketService {
  final WebSocketChannelFactory _channelFactory;
  final _eventController = StreamController<RealtimeEvent>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  bool _isConnected = false;
  bool _shouldReconnect = false;
  String _httpBaseUrl = 'http://127.0.0.1:3000';
  String _token = '';

  WebSocketService({WebSocketChannelFactory? channelFactory})
      : _channelFactory = channelFactory ?? WebSocketChannel.connect;

  Stream<RealtimeEvent> get events => _eventController.stream;
  Stream<bool> get connectionState => _connectionController.stream;
  bool get isConnected => _isConnected;

  Uri buildWsUri(String httpBaseUrl, String token) {
    final parsed = Uri.parse(httpBaseUrl.trim());
    final scheme = parsed.scheme == 'https' ? 'wss' : 'ws';
    return parsed.replace(
      scheme: scheme,
      path: '/ws',
      queryParameters: {
        if (token.trim().isNotEmpty) 'token': token.trim(),
      },
    );
  }

  Future<void> connect({
    required String httpBaseUrl,
    required String token,
  }) async {
    _httpBaseUrl = httpBaseUrl;
    _token = token;
    _shouldReconnect = true;
    await _openConnection();
  }

  Future<void> _openConnection() async {
    _reconnectTimer?.cancel();
    await _subscription?.cancel();
    try {
      await _channel?.sink.close();
    } catch (_) {}

    if (_token.trim().isEmpty) {
      _setConnected(false);
      return;
    }

    try {
      final uri = buildWsUri(_httpBaseUrl, _token);
      _channel = _channelFactory(uri);
      await _channel!.ready;
      _setConnected(true);

      _subscription = _channel!.stream.listen(
        (raw) {
          _handleIncomingMessage(raw);
        },
        onError: (_) {
          _setConnected(false);
          _scheduleReconnect();
        },
        onDone: () {
          _setConnected(false);
          _scheduleReconnect();
        },
      );
    } catch (_) {
      _setConnected(false);
      _scheduleReconnect();
    }
  }

  void _handleIncomingMessage(dynamic raw) {
    try {
      final map = jsonDecode(raw.toString());
      if (map is Map<String, dynamic>) {
        final event = RealtimeEvent.fromJson(map);
        _eventController.add(event);
      }
    } catch (_) {
      // Ignore malformed payloads
    }
  }

  /// Allows injecting a local/simulated event when offline or in demo mode.
  void emitLocalEvent(RealtimeEvent event) {
    _eventController.add(event);
  }

  void _setConnected(bool value) {
    if (_isConnected != value) {
      _isConnected = value;
      if (!_connectionController.isClosed) {
        _connectionController.add(value);
      }
    }
  }

  void _scheduleReconnect() {
    if (!_shouldReconnect) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 6), () {
      if (_shouldReconnect) {
        _openConnection();
      }
    });
  }

  Future<void> disconnect() async {
    _shouldReconnect = false;
    _reconnectTimer?.cancel();
    await _subscription?.cancel();
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _setConnected(false);
  }

  Future<void> dispose() async {
    await disconnect();
    await _eventController.close();
    await _connectionController.close();
  }
}
