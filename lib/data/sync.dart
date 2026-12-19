import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Offline-first sync with Supabase.
///  • every change is applied locally first, cached on the device and queued in an "outbox";
///  • the outbox is pushed to Supabase (upsert) as soon as the network allows;
///  • Realtime brings changes made on the user's other devices.
/// Works the same on Android, Web and Windows (shared_preferences + supabase).
class SyncEngine {
  SyncEngine(this.sb, this.uid, this.prefs);
  final SupabaseClient sb;
  final String uid;
  final SharedPreferences prefs;

  static const tables = ['categories', 'transactions', 'goals', 'contributions', 'reminders'];

  String get _cacheKey => 'av.cache.$uid';
  String get _outboxKey => 'av.outbox.$uid';

  RealtimeChannel? _channel;
  Timer? _retry;
  bool _flushing = false;

  /// 'ok' | 'syncing' | 'off'
  String state = 'syncing';
  void Function()? onState;

  // ── local cache ─────────────────────────────────────────
  Map<String, dynamic>? loadCache() {
    final s = prefs.getString(_cacheKey);
    if (s == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(s) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCache(Map<String, dynamic> data) => prefs.setString(_cacheKey, jsonEncode(data));

  // ── outbox ──────────────────────────────────────────────
  List<Map<String, dynamic>> get outbox {
    final s = prefs.getString(_outboxKey);
    if (s == null) return [];
    try {
      return [for (final x in jsonDecode(s) as List) Map<String, dynamic>.from(x as Map)];
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveOutbox(List<Map<String, dynamic>> ob) => prefs.setString(_outboxKey, jsonEncode(ob));

  Set<String> get pendingKeys => {for (final o in outbox) '${o['table']}|${o['row']['id'] ?? ''}'};

  /// Queue a row (latest version wins) and try to send it.
  Future<void> push(String table, Map<String, dynamic> row) async {
    final ob = outbox;
    final key = '$table|${row['id'] ?? ''}';
    ob.removeWhere((o) => '${o['table']}|${o['row']['id'] ?? ''}' == key);
    ob.add({'table': table, 'row': row});
    await _saveOutbox(ob);
    unawaited(flush());
  }

  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      var ob = outbox;
      if (ob.isEmpty) {
        _setState('ok');
        return;
      }
      _setState('syncing');
      final byTable = <String, List<Map<String, dynamic>>>{};
      for (final o in ob) {
        (byTable[o['table'] as String] ??= []).add(Map<String, dynamic>.from(o['row'] as Map));
      }
      for (final e in byTable.entries) {
        if (e.key == 'user_state') {
          await sb.from('user_state').upsert(e.value.last, onConflict: 'user_id');
        } else {
          await sb.from(e.key).upsert(e.value, onConflict: 'user_id,id');
        }
        // remove only what we just sent (newer edits made meanwhile stay queued)
        final sent = {for (final r in e.value) '${e.key}|${r['id'] ?? ''}|${r['updated_at']}'};
        ob = outbox..removeWhere((o) => sent.contains('${o['table']}|${o['row']['id'] ?? ''}|${o['row']['updated_at']}'));
        await _saveOutbox(ob);
      }
      _setState(outbox.isEmpty ? 'ok' : 'syncing');
    } catch (_) {
      _setState('off');
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 15), flush);
    } finally {
      _flushing = false;
    }
  }

  // ── pull everything (data per user is small) ────────────
  Future<Map<String, List<Map<String, dynamic>>>?> pullAll() async {
    try {
      final out = <String, List<Map<String, dynamic>>>{};
      for (final t in tables) {
        final rows = await sb.from(t).select().eq('user_id', uid);
        out[t] = [for (final r in rows) Map<String, dynamic>.from(r)];
      }
      final us = await sb.from('user_state').select().eq('user_id', uid).maybeSingle();
      out['user_state'] = us == null ? [] : [Map<String, dynamic>.from(us)];
      return out;
    } catch (_) {
      _setState('off');
      return null;
    }
  }

  // ── realtime ────────────────────────────────────────────
  void listen(void Function(String table, Map<String, dynamic> row) onRow) {
    _channel?.unsubscribe();
    var ch = sb.channel('vault-$uid');
    for (final t in [...tables, 'user_state']) {
      ch = ch.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: t,
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: uid),
        callback: (p) {
          if (p.newRecord.isNotEmpty) onRow(t, Map<String, dynamic>.from(p.newRecord));
        },
      );
    }
    _channel = ch..subscribe();
  }

  void dispose() {
    _retry?.cancel();
    _channel?.unsubscribe();
  }

  Future<void> clearLocal() async {
    await prefs.remove(_cacheKey);
    await prefs.remove(_outboxKey);
  }

  void _setState(String s) {
    if (state == s) return;
    state = s;
    onState?.call();
  }
}
