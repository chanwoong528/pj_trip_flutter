import 'package:pj_trip/domain/day_plan.dart';
import 'package:sqflite/sqflite.dart';

/// All reads and writes share the parent itinerary transaction.
abstract final class PlanStore {
  static Future<Map<int, DayPlan>> read(
    Transaction txn, {
    int? travelId,
    int? tripId,
  }) async {
    final where = tripId != null
        ? ' WHERE t.id = ?'
        : travelId != null
        ? ' WHERE t.travelId = ?'
        : '';
    final args = [if (tripId != null || travelId != null) tripId ?? travelId!];
    final days = await txn.rawQuery(
      'SELECT d.* FROM plan_day d JOIN trip t ON t.id=d.tripId$where',
      args,
    );
    final places = await txn.rawQuery(
      'SELECT p.tripId, s.* FROM plan_stop s JOIN place p ON p.id=s.placeId '
      'JOIN trip t ON t.id=p.tripId$where',
      args,
    );
    final routes = await txn.rawQuery(
      'SELECT p.tripId, l.* FROM plan_leg l JOIN place p ON p.id=l.origin '
      'JOIN place q ON q.id=l.destination AND q.tripId=p.tripId '
      'JOIN trip t ON t.id=p.tripId$where',
      args,
    );
    final settings = {for (final row in days) row['tripId'] as int: row};
    final stops = <int, Map<int, StopPlan>>{};
    final legs = <int, Map<LegKey, LegPlan>>{};
    for (final row in places) {
      (stops[row['tripId'] as int] ??= {})[row['placeId'] as int] =
          StopPlan.fromJson(row);
    }
    for (final row in routes) {
      (legs[row['tripId'] as int] ??= {})[(
        row['origin'] as int,
        row['destination'] as int,
      )] = DayPlan.readLeg(
        row,
      );
    }
    return {
      for (final id in {...settings.keys, ...stops.keys, ...legs.keys})
        id: DayPlan(
          first: settings[id]?['first'] as int?,
          end: settings[id]?['end'] as int?,
          reserve: settings[id]?['reserve'] as int? ?? 0,
          buffer: settings[id]?['buffer'] as int? ?? 10,
          stops: stops[id] ?? const {},
          legs: legs[id] ?? const {},
        ),
    };
  }

  static Future<DayPlan> day(Transaction txn, int id) async =>
      (await read(txn, tripId: id))[id] ?? const DayPlan.empty();

  static Future<void> write(
    Transaction txn,
    int dayId,
    DayPlan plan,
    List<int> ids,
  ) async {
    if (plan.forPlaces(ids) != plan) {
      throw ArgumentError('Visit outside this day.');
    }
    final batch = txn.batch();
    batch.delete('plan_day', where: 'tripId=?', whereArgs: [dayId]);
    // Clear only rows for the checked day. Cross-day edges are inactive and
    // may still be required for the undo of a pending move.
    const keys = '(SELECT id FROM place WHERE tripId=?)';
    batch.delete('plan_stop', where: 'placeId IN $keys', whereArgs: [dayId]);
    batch.delete(
      'plan_leg',
      where: 'origin IN $keys AND destination IN $keys',
      whereArgs: [dayId, dayId],
    );
    if (plan.hasDaySettings) {
      batch.insert('plan_day', {'tripId': dayId, ...plan.settings});
    }
    for (final e in plan.stops.entries) {
      batch.insert('plan_stop', {'placeId': e.key, ...e.value.toJson()});
    }
    for (final e in plan.legs.entries) {
      batch.insert('plan_leg', {
        'origin': e.key.$1,
        'destination': e.key.$2,
        'mode': e.value.mode.name,
        'minutes': e.value.minutes,
      });
    }
    await batch.commit(noResult: true);
  }

  static Future<void> unlink(Transaction txn, int id) async {
    await txn.delete(
      'plan_leg',
      where: 'origin=? OR destination=?',
      whereArgs: [id, id],
    );
  }
}
