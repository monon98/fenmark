import 'package:flutter/material.dart';

import '../../fund/presentation/fund_offerings_page.dart';
import 'special_data_pages.dart';

/// 新股与募资：A 股申购 / 港股新股 / 新发基金统一入口。
class NewSharePage extends StatelessWidget {
  const NewSharePage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: const Text('新股与募资'),
          bottom: const TabBar(
            labelPadding: EdgeInsets.symmetric(horizontal: 4),
            padding: EdgeInsets.symmetric(horizontal: 8),
            tabs: [
              Tab(text: 'A 股申购'),
              Tab(text: '港股新股'),
              Tab(text: '新发基金'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [IpoCalendarView(), HkIpoView(), FundOfferingsView()],
        ),
      ),
    );
  }
}
