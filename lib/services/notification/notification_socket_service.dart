import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../models/notification.dart';
import '../api_url.dart';

class NotificationSocketService {
  NotificationSocketService({this.audience = 'admin'});

  final String audience;

  final StreamController<AppNotification> _controller =
      StreamController<AppNotification>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _channelSubscription;
  Timer? _reconnectTimer;
  bool _isDisposed = false;
  bool _isConnected = false;
  int _reconnectAttempts = 0;

  Stream<AppNotification> get stream => _controller.stream;

  void connect() {
    if (_isDisposed || _isConnected) return;
    _openChannel();
  }

  void _openChannel() {
    if (_isDisposed) return;

    _cleanupChannel();

    try {
      final uri = Uri.parse(ApiUrl.notificationWs(audience: audience));
      if (kDebugMode) {
        print('[NotificationWS] Connecting to $uri');
      }
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      _isConnected = true;

      _channelSubscription = channel.stream.listen(
        (message) {
          _reconnectAttempts = 0;
          if (kDebugMode) {
            print('[NotificationWS] Received: $message');
          }
          _handleMessage(message);
        },
        onError: (error) {
          if (kDebugMode) {
            print('[NotificationWS] Error: $error');
          }
          _isConnected = false;
          _scheduleReconnect();
        },
        onDone: () {
          if (kDebugMode) {
            print('[NotificationWS] Closed');
          }
          _isConnected = false;
          _scheduleReconnect();
        },
        cancelOnError: true,
      );
    } catch (e) {
      if (kDebugMode) {
        print('[NotificationWS] Connect exception: $e');
      }
      _isConnected = false;
      _scheduleReconnect();
    }
  }

  void _handleMessage(dynamic message) {
    try {
      final decoded = message is String ? jsonDecode(message) : message;
      if (decoded is! Map) return;

      final map = Map<String, dynamic>.from(decoded);
      final dynamic nested = map['data'] ?? map['notification'] ?? map['payload'];
      final payload = nested is Map
          ? Map<String, dynamic>.from(nested)
          : map;

      if (!payload.containsKey('title') && !payload.containsKey('id')) {
        return;
      }

      final notification =
          AppNotification.fromJson(payload).copyWith(isUnread: true);
      if (!_controller.isClosed) {
        _controller.add(notification);
      }
    } catch (_) {
      // Ignore malformed or heartbeat frames.
    }
  }

  void _scheduleReconnect() {
    if (_isDisposed) return;
    if (_reconnectTimer?.isActive ?? false) return;

    _reconnectAttempts += 1;
    final delaySeconds = (_reconnectAttempts * 2).clamp(2, 10);
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      if (!_isDisposed) {
        _openChannel();
      }
    });
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _isConnected = false;
    _cleanupChannel();
  }

  void _cleanupChannel() {
    _channelSubscription?.cancel();
    _channelSubscription = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _isDisposed = true;
    disconnect();
    _controller.close();
  }
}
