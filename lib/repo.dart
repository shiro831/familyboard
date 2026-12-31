import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';

abstract class Repo {
  Future<String?> load();
  Future<void> save(String json);
  Future<String?> getPin();
  Future<void> setPin(String hash);
  Future<void> keepCorrupt(String raw);
}

String pinHash(String pin) => sha256.convert(utf8.encode('fb-salt:$pin')).toString();

/// IndexedDB（Hive）に保存。外部送信はしない。
class HiveRepo implements Repo {
  late Box<String> _box;
  static Future<HiveRepo> open() async {
    await Hive.initFlutter();
    final r = HiveRepo();
    r._box = await Hive.openBox<String>('family_board');
    return r;
  }

  @override
  Future<String?> load() async => _box.get('state');
  @override
  Future<void> save(String json) => _box.put('state', json);
  @override
  Future<String?> getPin() async => _box.get('pin');
  @override
  Future<void> setPin(String hash) => _box.put('pin', hash);
  @override
  Future<void> keepCorrupt(String raw) => _box.put('state_corrupt', raw);
}

class MemRepo implements Repo {
  String? state, pin;
  bool failNext = false;
  @override
  Future<String?> load() async => state;
  @override
  Future<void> save(String json) async {
    if (failNext) {
      failNext = false;
      throw Exception('fail');
    }
    state = json;
  }

  @override
  Future<String?> getPin() async => pin;
  @override
  Future<void> setPin(String hash) async => pin = hash;
  @override
  Future<void> keepCorrupt(String raw) async {}
}
