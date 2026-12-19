import 'package:alcreovault/core/util.dart';
import 'package:alcreovault/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('amounts are parsed in Algerian / French / English formats', () {
    expect(parseAmount('35 000'), 35000);
    expect(parseAmount('35.000,50'), 35000.5);
    expect(parseAmount('1250.75'), 1250.75);
    expect(parseAmount(''), null);
    expect(parseAmount('abc'), null);
  });

  test('DA formatting uses non-breaking spaces and hides in privacy mode', () {
    expect(fmtDA(35000), '\u206635\u00A0000\u00A0DA\u2069');
    expect(fmtDA(-1200), '\u2066-1\u00A0200\u00A0DA\u2069');
    expect(fmtDA(5, hide: true).contains('••••'), true);
  });

  test('months move across years', () {
    expect(addMonths('2026-12', 1), '2027-01');
    expect(addMonths('2026-01', -1), '2025-12');
  });

  test('rows survive a round trip through Supabase maps', () {
    final x = Tx(id: 'a', amount: 1500, type: 'expense', date: '2026-12-19', cat: 'c1', ben: 'Ardis', rec: true);
    final back = Tx.fromRow(x.toRow('user-1'));
    expect(back.amount, 1500);
    expect(back.rec, true);
    expect(back.ben, 'Ardis');
    final child = x.copyAsChild('2027-01', 19);
    expect(child.id, 'r_a_2027-01');
    expect(child.parent, 'a');
    final us = UserState(balances: {'2026-12': 40000}, budgets: {'c1': 12000}, skips: ['a|2027-02']);
    final us2 = UserState.fromRow(us.toRow('user-1'));
    expect(us2.balances['2026-12'], 40000);
    expect(us2.skips.single, 'a|2027-02');
  });

  test('ids look like UUIDs', () {
    expect(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$').hasMatch(newId()), true);
  });
}
