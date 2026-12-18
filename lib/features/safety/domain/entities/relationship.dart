// lib/features/safety/domain/entities/relationship.dart
import 'package:equatable/equatable.dart';

/// Blocages entre le membre courant et un autre membre.
class Relationship extends Equatable {
  final bool blockedByMe;
  final bool blockedMe;

  const Relationship({this.blockedByMe = false, this.blockedMe = false});

  /// Aucun échange n'est possible si l'un des deux a bloqué l'autre.
  bool get canInteract => !blockedByMe && !blockedMe;

  @override
  List<Object?> get props => [blockedByMe, blockedMe];
}
