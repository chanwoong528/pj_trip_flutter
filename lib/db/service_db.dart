import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class ServiceDB {
  static Future<Database> getDatabase() async {
    final database = await openDatabase(
      join(await getDatabasesPath(), 'pj_trip_v3.db'),
    );
    return database;
  }

  static Future<void> initTables(Database database) async {
    try {
      await database.execute("""
    CREATE TABLE IF NOT EXISTS travel (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      travelName TEXT,
      placeName TEXT,
      lat REAL,
      lng REAL,
      isSponsored INTEGER DEFAULT 0,
      sponsorName TEXT,
      description TEXT,
      placeAddress TEXT,
      navigationUrl TEXT,
      boundsLowLatitude REAL,
      boundsLowLongitude REAL,
      boundsHighLatitude REAL,
      boundsHighLongitude REAL
    )
  """);

      await database.execute("""
    CREATE TABLE IF NOT EXISTS trip (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      travelId INTEGER,
      tripName TEXT,
      tripOrder INTEGER
    )
  """);

      await database.execute("""
    CREATE TABLE IF NOT EXISTS place (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      tripId INTEGER,
      placeOrder INTEGER,
      placeName TEXT,
      lat REAL,
      lng REAL,
      placeAddress TEXT,
      navigationUrl TEXT
    )
  """);
      debugPrint('travel tables created');
    } catch (e) {
      debugPrint(e.toString());
    }
  }
}
