// lib/features/notifications/presentation/providers/notification_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/network_providers.dart';
import '../../../../core/network/socket_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../requests/presentation/providers/request_providers.dart';
import '../../data/datasources/notification_remote_datasource.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/usecases/notification_usecases.dart';

// --- Infrastructure ---
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl(
    NotificationRemoteDatasourceImpl(ref.watch(apiClientProvider)),
  );
});

// --- Usecases ---
final getNotificationsUsecaseProvider =
    Provider((ref) => GetNotificationsUsecase(ref.watch(notificationRepositoryProvider)));
final getUnreadNotificationCountUsecaseProvider =
    Provider((ref) => GetUnreadNotificationCountUsecase(ref.watch(notificationRepositoryProvider)));
final markNotificationReadUsecaseProvider =
    Provider((ref) => MarkNotificationReadUsecase(ref.watch(notificationRepositoryProvider)));

// --- État ---
class NotificationsState {
  final List<AppNotification> items;
  final int unreadCount;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasLoaded;
  final String? nextCursor;
  final String? errorMessage;

  const NotificationsState({
    this.items = const [],
    this.unreadCount = 0,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.nextCursor,
    this.errorMessage,
  });

  NotificationsState copyWith({
    List<AppNotification>? items,
    int? unreadCount,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasLoaded,
    String? nextCursor,
    bool clearCursor = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Centre de notifications du membre connecté.
///
/// Le compteur est chargé une fois, puis tenu à jour par la socket : aucune
/// interrogation périodique du serveur. La liste complète n'est chargée qu'à
/// l'ouverture de l'écran.
class NotificationsNotifier extends StateNotifier<NotificationsState> {
  NotificationsNotifier({
    required GetNotificationsUsecase getNotifications,
    required GetUnreadNotificationCountUsecase getUnreadCount,
    required MarkNotificationReadUsecase markRead,
    required void Function(String requestId) onRequestChanged,
    required bool enabled,
  })  : _getNotifications = getNotifications,
        _getUnreadCount = getUnreadCount,
        _markRead = markRead,
        _onRequestChanged = onRequestChanged,
        super(const NotificationsState()) {
    if (!enabled) return;

    final socket = SocketClient.instance;
    _subscriptions.addAll([
      socket.notifications.listen(_onIncoming),
      socket.notificationReads.listen(_onReadElsewhere),
      // Après une coupure, des notifications ont pu être manquées.
      socket.reconnects.listen((_) => refresh()),
    ]);
    refreshCount();
  }

  final GetNotificationsUsecase _getNotifications;
  final GetUnreadNotificationCountUsecase _getUnreadCount;
  final MarkNotificationReadUsecase _markRead;
  final void Function(String requestId) _onRequestChanged;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  void _onIncoming(Map<String, dynamic> json) {
    final AppNotification notification;
    try {
      notification = AppNotification.fromJson(json);
    } catch (_) {
      return;
    }
    if (state.items.any((n) => n.id == notification.id)) return;

    state = state.copyWith(
      items: state.hasLoaded ? [notification, ...state.items] : state.items,
      unreadCount: state.unreadCount + 1,
    );

    // L'autre partie vient de faire évoluer un colis : les écrans ouverts
    // doivent refléter le nouveau statut sans rafraîchissement manuel.
    final requestId = notification.requestId;
    if (requestId != null) _onRequestChanged(requestId);
  }

  /// Notification lue depuis un autre appareil du même membre.
  void _onReadElsewhere(Map<String, dynamic> json) {
    if (json['all'] == true) {
      state = state.copyWith(
        items: [for (final n in state.items) n.markRead()],
        unreadCount: 0,
      );
      return;
    }
    final id = json['id'] as String?;
    final target = state.items.where((n) => n.id == id && !n.isRead);
    if (target.isEmpty) {
      refreshCount();
      return;
    }
    state = state.copyWith(
      items: [for (final n in state.items) if (n.id == id) n.markRead() else n],
      unreadCount: (state.unreadCount - 1).clamp(0, 1 << 30),
    );
  }

  Future<void> refreshCount() async {
    final result = await _getUnreadCount();
    if (!mounted) return;
    result.fold((_) {}, (count) => state = state.copyWith(unreadCount: count));
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final (pageResult, countResult) = await (_getNotifications(), _getUnreadCount()).wait;
    if (!mounted) return;

    pageResult.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (page) => state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        items: page.items,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
      ),
    );
    countResult.fold((_) {}, (count) => state = state.copyWith(unreadCount: count));
  }

  Future<void> loadMore() async {
    if (state.nextCursor == null || state.isLoadingMore) return;
    state = state.copyWith(isLoadingMore: true);
    final result = await _getNotifications(cursor: state.nextCursor);
    if (!mounted) return;
    result.fold(
      (failure) => state = state.copyWith(isLoadingMore: false),
      (page) => state = state.copyWith(
        isLoadingMore: false,
        items: [...state.items, ...page.items],
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
      ),
    );
  }

  /// Marquage optimiste : l'interface réagit tout de suite, l'appel réseau
  /// suit en arrière-plan.
  Future<void> markRead(AppNotification notification) async {
    if (notification.isRead) return;
    state = state.copyWith(
      items: [for (final n in state.items) if (n.id == notification.id) n.markRead() else n],
      unreadCount: (state.unreadCount - 1).clamp(0, 1 << 30),
    );
    await _markRead(notification.id);
  }

  Future<void> markAllRead() async {
    final previous = state;
    state = state.copyWith(
      items: [for (final n in state.items) n.markRead()],
      unreadCount: 0,
    );
    final result = await _markRead();
    if (!mounted) return;
    result.fold((_) => state = previous, (_) {});
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

final notificationsNotifierProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  // Recréé à chaque changement de compte : les notifications d'un membre ne
  // doivent jamais s'afficher dans la session d'un autre.
  final userId = ref.watch(authNotifierProvider.select((s) => s.user?.id));
  return NotificationsNotifier(
    getNotifications: ref.watch(getNotificationsUsecaseProvider),
    getUnreadCount: ref.watch(getUnreadNotificationCountUsecaseProvider),
    markRead: ref.watch(markNotificationReadUsecaseProvider),
    onRequestChanged: (id) => ref.read(requestActionsProvider).onRemoteChange(id),
    enabled: userId != null,
  );
});

final unreadNotificationCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsNotifierProvider.select((s) => s.unreadCount));
});
