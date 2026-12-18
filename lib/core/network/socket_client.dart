import 'dart:async';

import 'dart:convert';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../demo/demo_bridge.dart';
import '../demo/demo_mode.dart';

import 'api_config.dart';
import 'token_storage.dart';

/// Connexion temps réel au serveur Node (Socket.IO).
///
/// Remplace `Realtime` d'Appwrite. Une seule socket est partagée par toute
/// l'application. Le serveur y abonne d'office le membre à ses notifications
/// et à ses compteurs ; chaque écran de discussion rejoint en plus la room de
/// sa conversation et la quitte en se fermant.
class SocketClient {
  SocketClient._();

  static final SocketClient instance = SocketClient._();

  io.Socket? _socket;

  /// Conversations rejointes : le serveur oublie les rooms d'une socket
  /// déconnectée, il faut donc les rejoindre à nouveau à chaque reconnexion
  /// (sinon le chat cesse silencieusement de se mettre à jour après une
  /// coupure réseau).
  final Set<String> _joined = {};

  final _messages = StreamController<Map<String, dynamic>>.broadcast();
  final _readReceipts = StreamController<Map<String, dynamic>>.broadcast();
  final _typing = StreamController<Map<String, dynamic>>.broadcast();
  final _conversationUpdates = StreamController<Map<String, dynamic>>.broadcast();
  final _notifications = StreamController<Map<String, dynamic>>.broadcast();
  final _notificationReads = StreamController<Map<String, dynamic>>.broadcast();
  final _reconnects = StreamController<void>.broadcast();

  /// Messages entrants de toutes les conversations rejointes ; les écrans
  /// filtrent sur l'identifiant qui les concerne.
  Stream<Map<String, dynamic>> get messages => _messages.stream;

  /// Accusés de lecture : `{conversationId, readerId, at}`.
  Stream<Map<String, dynamic>> get readReceipts => _readReceipts.stream;

  /// Indicateur de saisie : `{conversationId, userId, isTyping}`.
  Stream<Map<String, dynamic>> get typing => _typing.stream;

  /// Dernier message et non-lus d'une conversation, pour la liste et le badge.
  Stream<Map<String, dynamic>> get conversationUpdates => _conversationUpdates.stream;

  Stream<Map<String, dynamic>> get notifications => _notifications.stream;

  Stream<Map<String, dynamic>> get notificationReads => _notificationReads.stream;

  /// Émis après chaque reconnexion : les écrans rechargent ce qu'ils ont pu
  /// manquer pendant la coupure.
  Stream<void> get reconnects => _reconnects.stream;

  bool get isConnected => kDemoMode ? _demoWired : (_socket?.connected ?? false);

  /// En mode démo, les évènements viennent du serveur de démonstration du
  /// navigateur, branché une seule fois.
  bool _demoWired = false;

  void _wireDemo() {
    if (_demoWired) return;
    _demoWired = true;
    void pipe(String event, StreamController<Map<String, dynamic>> controller) {
      DemoBridge.on(event, (json) {
        final data = jsonDecode(json);
        if (data is Map) controller.add(Map<String, dynamic>.from(data));
      });
    }

    pipe('message:new', _messages);
    pipe('message:read', _readReceipts);
    pipe('typing', _typing);
    pipe('conversation:updated', _conversationUpdates);
    pipe('notification:new', _notifications);
    pipe('notification:read', _notificationReads);
  }

  /// Ouvre la connexion si nécessaire. Sans token, on ne tente rien : le
  /// serveur refuserait la poignée de main.
  Future<void> connect() async {
    if (kDemoMode) return _wireDemo();

    final token = await TokenStorage.read();
    if (token == null) return;

    if (_socket != null) {
      // Le token a pu changer (reconnexion sur un autre compte, mot de passe
      // modifié) : il faut refaire la poignée de main avec le nouveau.
      final socket = _socket!;
      final current = (socket.auth as Map?)?['token'];
      socket.auth = {'token': token};
      if (current != token && socket.connected) socket.disconnect();
      if (!socket.connected) socket.connect();
      return;
    }

    final socket = io.io(
      ApiConfig.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .disableAutoConnect()
          .setReconnectionDelay(1000)
          .setReconnectionDelayMax(8000)
          .build(),
    );

    void pipe(String event, StreamController<Map<String, dynamic>> controller) {
      socket.on(event, (data) {
        if (data is Map) controller.add(Map<String, dynamic>.from(data));
      });
    }

    pipe('message:new', _messages);
    pipe('message:read', _readReceipts);
    pipe('typing', _typing);
    pipe('conversation:updated', _conversationUpdates);
    pipe('notification:new', _notifications);
    pipe('notification:read', _notificationReads);

    var hasConnectedOnce = false;
    socket.onConnect((_) {
      for (final id in _joined) {
        socket.emit('conversation:join', id);
      }
      if (hasConnectedOnce) _reconnects.add(null);
      hasConnectedOnce = true;
    });

    _socket = socket;
    socket.connect();
  }

  /// Rejoint la room d'une conversation pour en recevoir les messages.
  Future<void> joinConversation(String conversationId) async {
    _joined.add(conversationId);
    await connect();
    if (_socket?.connected ?? false) _socket!.emit('conversation:join', conversationId);
    // Sinon, `onConnect` s'en chargera dès que la connexion sera établie.
  }

  void leaveConversation(String conversationId) {
    _joined.remove(conversationId);
    _socket?.emit('conversation:leave', conversationId);
  }

  /// Signale à l'interlocuteur que l'on est en train d'écrire.
  void sendTyping(String conversationId, {required bool isTyping}) {
    if (kDemoMode) {
      DemoBridge.emit('typing', jsonEncode({'conversationId': conversationId, 'isTyping': isTyping}));
      return;
    }
    if (!isConnected) return;
    _socket!.emit('typing', {'conversationId': conversationId, 'isTyping': isTyping});
  }

  /// À appeler à la déconnexion : la socket porte le token de l'utilisateur.
  void disconnect() {
    _joined.clear();
    _socket?.dispose();
    _socket = null;
  }
}
