import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:gamico/features/game/utilities/roll_call.dart';

/// Someone who was not at the table asks to play its rematch: a spectator who
/// tapped "Rejoindre la prochaine partie", or a friend who opened a "Revanche !"
/// link shared from the end-of-game screen.
///
/// They have no seat, so they cannot vote. They put their name down on the
/// table's event log instead ([request]); whoever creates the rematch seats
/// them in it as long as there is room (see
/// `GamicoRemoteGameCubit.configureReplayVote(maxSeats:)`), and they learn the
/// new game's id from the same `IDENTIFICATION` event the players follow
/// ([watchRematch]).
///
/// A game that replays on the same node instead (8 Américain) does its own
/// seating, then lets the newcomer past the roster the table was sealed with
/// ([admitToSealedRoster]).
class GamicoReplayJoin {
  GamicoReplayJoin._();

  /// `{type: REPLAY_JOIN, user_id, data: {n: name}}` on `games/<id>/events`.
  static const String joinEvent = "REPLAY_JOIN";

  /// Takes back a [joinEvent].
  static const String cancelEvent = "REPLAY_JOIN_CANCEL";

  /// Marks a game node played between friends (a friend room, or the rematch
  /// of one): only those take newcomers.
  static const String friendField = "friend";

  static DatabaseReference _game(String gameId) =>
      FirebaseDatabase.instance.ref("games/$gameId");

  /// Puts [userId] down for the rematch of [gameId].
  static Future<void> request(String gameId, String userId, String name) =>
      _event(gameId, userId, joinEvent, {"n": name});

  /// Withdraws a [request].
  static Future<void> cancel(String gameId, String userId) =>
      _event(gameId, userId, cancelEvent, null);

  static Future<void> _event(
    String gameId,
    String userId,
    String type,
    Map<String, dynamic>? data,
  ) async {
    if (gameId.isEmpty || userId.isEmpty) return;
    try {
      await _game(gameId)
          .child("events")
          .push()
          .set({"type": type, "user_id": userId, "data": ?data})
          .timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint("⚠️ GamicoReplayJoin $type error => $e");
    }
  }

  /// Follows [gameId] until its players move to a rematch, then says whether
  /// [userId] was given a seat in it.
  ///
  /// Only events from now on are read: an `IDENTIFICATION` already in the log
  /// is a rematch that happened before the request, and whoever made it has
  /// already left this node. The subscription ends itself after the first
  /// rematch; cancel it to stop waiting.
  static StreamSubscription<DatabaseEvent> watchRematch(
    String gameId,
    String userId, {
    required void Function(String newGameId, bool seated) onRematch,
  }) {
    late final StreamSubscription<DatabaseEvent> sub;
    var done = false;
    sub = _game(gameId)
        .child("events")
        .limitToLast(1)
        .onChildAdded
        .listen((event) async {
          if (done) return;
          final raw = event.snapshot.value;
          if (raw is! Map || raw["type"] != "IDENTIFICATION") return;
          final data = raw["data"];
          final newGameId = data is Map ? data["id"]?.toString() : null;
          if (newGameId == null || newGameId.isEmpty || newGameId == gameId) {
            return;
          }
          done = true;
          unawaited(sub.cancel());
          onRematch(newGameId, await seatedIn(newGameId, userId));
        }, onError: (e) => debugPrint("⚠️ GamicoReplayJoin watch error => $e"));
    return sub;
  }

  /// Whether [userId] holds a seat under `games/<gameId>/players`.
  static Future<bool> seatedIn(String gameId, String userId) async {
    try {
      final snap = await _game(gameId)
          .child("players")
          .get()
          .timeout(const Duration(seconds: 6));
      final value = snap.value;
      final seats = value is Map
          ? value.values
          : value is List
          ? value
          : const [];
      return seats.any((p) => p is Map && p["user_id"] == userId);
    } catch (e) {
      debugPrint("⚠️ GamicoReplayJoin seatedIn error => $e");
      return false;
    }
  }

  /// Whether [gameId] is played between friends: a friend room (it has a
  /// `host_id`) or a rematch of one ([friendField]). False when unreadable.
  static Future<bool> isFriendTable(String gameId) async {
    if (gameId.isEmpty) return false;
    try {
      final snaps = await Future.wait([
        _game(gameId).child("host_id").get(),
        _game(gameId).child(friendField).get(),
      ]).timeout(const Duration(seconds: 5));
      return snaps[0].exists || snaps[1].value == true;
    } catch (e) {
      debugPrint("⚠️ GamicoReplayJoin isFriendTable error => $e");
      return false;
    }
  }

  /// Lets [userId] past the roster [gameId] was sealed with, for a game that
  /// seated them in a rematch played on the same node.
  ///
  /// Without it their own device, opening the table, would find a sealed
  /// roster without them and settle itself out as excluded; with it, it is
  /// a player reopening a sealed table, and catches up with the running game.
  /// Also takes a seat under `players`, as a link joiner would have. A table
  /// without a sealed roster has nothing to get past: only the seat is taken.
  static Future<bool> admitToSealedRoster(String gameId, String userId) async {
    if (gameId.isEmpty || userId.isEmpty) return false;
    try {
      final result = await _game(gameId)
          .child(kGamicoRollCallField)
          .runTransaction((current) {
            final verdict = GamicoRollCallVerdict.fromJson(current);
            if (verdict == null || verdict.players.contains(userId)) {
              return Transaction.abort();
            }
            return Transaction.success(
              GamicoRollCallVerdict({
                ...verdict.players,
                userId,
              }, verdict.reason).toJson(),
            );
          }, applyLocally: false)
          .timeout(const Duration(seconds: 8));
      // No roster at all (a table that predates it, or one that never sealed
      // one): nothing to get past, and the table is joined like any other.
      final sealed = GamicoRollCallVerdict.fromJson(result.snapshot.value);
      final admitted = sealed == null || sealed.players.contains(userId);

      if (admitted && !await seatedIn(gameId, userId)) {
        final now = DateTime.now().toUtc().toString();
        await _game(gameId)
            .child("players")
            .push()
            .set({
              "created_at": now,
              "updated_at": now,
              "user_id": userId,
              "status": "ACCEPTED",
            })
            .timeout(const Duration(seconds: 8));
      }
      return admitted;
    } catch (e) {
      debugPrint("⚠️ GamicoReplayJoin admitToSealedRoster error => $e");
      return false;
    }
  }
}
