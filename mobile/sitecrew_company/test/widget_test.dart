import 'package:flutter_test/flutter_test.dart';
import 'package:sitecrew_company/core/desk_demo.dart';
import 'package:sitecrew_company/core/parse.dart';

void main() {
  test('sample desk is ready to review', () {
    final desk = demoDesk();
    expect(desk.openJobs, 3);
    expect(desk.waiting, isNotEmpty);
    expect(desk.crew.where((person) => person.leader), isNotEmpty);
    expect(initialsOf('Harrow & Lime'), 'HL');
  });

  test('recent times stay compact', () {
    final now = DateTime(2026, 12, 11, 12);
    expect(timeAgo(now.subtract(const Duration(minutes: 30)).toIso8601String(), now: now), '30m');
    expect(timeAgo(now.subtract(const Duration(hours: 3)).toIso8601String(), now: now), '3h');
  });
}
