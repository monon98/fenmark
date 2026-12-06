import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/market/application/special_data_providers.dart';
import 'package:flutter_test/flutter_test.dart';

LimitUpLadder _ladder() => const LimitUpLadder(
  dates: ['20261207', '20261204'],
  days: [
    LadderDay(date: '20261207'),
    LadderDay(
      date: '20261204',
      boards: {
        'two_board': [
          LadderStock(thscode: '000001.SZ', name: '平安银行', boardNum: 2),
        ],
      },
    ),
  ],
);

void main() {
  test('盘前裁掉今天的空白首日', () {
    final trimmed = trimPendingLadderDay(
      _ladder(),
      DateTime(2026, 12, 7, 8, 30),
    );
    expect(trimmed.dates, ['20261204']);
    expect(trimmed.days.single.date, '20261204');
  });

  test('盘中保留当天（即使为空）', () {
    final trimmed = trimPendingLadderDay(_ladder(), DateTime(2026, 12, 7, 10));
    expect(trimmed.dates, ['20261207', '20261204']);
    expect(trimmed.days, hasLength(2));
  });

  test('当天已有梯队时盘前也不裁', () {
    final ladder = const LimitUpLadder(
      dates: ['20261207', '20261204'],
      days: [
        LadderDay(
          date: '20261207',
          boards: {
            'two_board': [
              LadderStock(thscode: '600000.SH', name: '浦发银行', boardNum: 2),
            ],
          },
        ),
        LadderDay(date: '20261204'),
      ],
    );
    final trimmed = trimPendingLadderDay(ladder, DateTime(2026, 12, 7, 8, 30));
    expect(trimmed.dates, ['20261207', '20261204']);
  });

  test('兼容 2026-12-07 的日期写法', () {
    const ladder = LimitUpLadder(
      dates: ['2026-12-07', '2026-12-04'],
      days: [
        LadderDay(date: '2026-12-07'),
        LadderDay(date: '2026-12-04'),
      ],
    );
    final trimmed = trimPendingLadderDay(ladder, DateTime(2026, 12, 7, 0, 5));
    expect(trimmed.dates, ['2026-12-04']);
    expect(trimmed.days.single.date, '2026-12-04');
  });
}
