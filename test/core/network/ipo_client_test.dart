import 'package:flutter_test/flutter_test.dart';

import '../../support/special_data_client_support.dart';

void main() {
  test('新股日历：market/status 必填透传，缺失字段容错', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/ipo/calendar-list');
      expect(options.queryParameters, {'market': 'bj', 'status': 'upcoming'});
      return jsonBody(
        okData({
          'item': [
            {
              'thscode': '920001.BJ',
              'ticker': '920001',
              'name': '示例股份',
              'subscription_code': '920001',
              'subscription_date': '2026-12-08',
              'listing_date': null,
              'issue_price': null,
            },
          ],
        }),
      );
    });
    final items = await specialClient(adapter)
        .fetchIpoCalendar(market: 'bj', status: 'upcoming');
    expect(items.single.name, '示例股份');
    expect(items.single.listingDate, isNull);
    expect(items.single.issuePrice, isNull);
  });

  test('港股新股：认购日历保留招股价文本、入场费与代码为空', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/hk-share/ipo/calendar-list');
      expect(options.queryParameters, {'status': 'subscribable'});
      return jsonBody(
        okData({
          'status': 'subscribable',
          'item': [
            {
              'issue_code': 'HK6157',
              'thscode': null,
              'name': '瘦西湖文旅',
              'listing_date': null,
              'issue_price': null,
              'currency': 'HKD',
              'subscription_end_date': '2026-10-20',
              'entry_fee': 5121.14,
              'issue_price_text': '3.92-5.07',
            },
          ],
        }),
      );
    });
    final items = await specialClient(adapter)
        .fetchHkIpoCalendar('subscribable');
    expect(items.single.issueCode, 'HK6157');
    expect(items.single.thscode, isNull);
    expect(items.single.name, '瘦西湖文旅');
    expect(items.single.issuePriceText, '3.92-5.07');
    expect(items.single.entryFee, 5121.14);
    expect(items.single.subscriptionEndDate, '2026-10-20');
  });

  test('港股新股：递表分页 has_next 与发行详情价格区间', () async {
    final adapter = StubAdapter((options) async {
      if (options.path == '/api/hk-share/ipo/application-list') {
        expect(options.queryParameters, {'page': '2'});
        return jsonBody(
          okData({
            'item': [
              {
                'company_name': 'Pinnacle Marine Holdings Ltd',
                'application_date': '2026-10-08',
              },
            ],
            'pagination': {
              'page': 2,
              'size': 50,
              'total': null,
              'has_next': true,
            },
          }),
        );
      }
      expect(options.path, '/api/hk-share/ipo/issue-detail');
      expect(options.queryParameters, {'issue_code': 'HK2636'});
      return jsonBody(
        okData({
          'issue_code': 'HK2636',
          'currency': 'HKD',
          'issue_price_range': {'lower': 35.3, 'upper': 38.8},
          'lot_size': 100,
          'entry_fee': 3919.13,
        }),
      );
    });
    final client = specialClient(adapter);
    final page = await client.fetchHkIpoApplications(page: 2);
    expect(page.page, 2);
    expect(page.size, 50);
    expect(page.total, isNull);
    expect(page.hasNext, isTrue);
    expect(page.items.single.companyName, contains('Pinnacle'));

    final detail = await client.fetchHkIpoIssueDetail('HK2636');
    expect(detail.issueCode, 'HK2636');
    expect(detail.issuePriceLower, 35.3);
    expect(detail.issuePriceUpper, 38.8);
    expect(detail.lotSize, 100);
    expect(detail.entryFee, 3919.13);
  });
}
