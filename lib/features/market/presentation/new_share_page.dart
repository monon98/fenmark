import 'package:flutter/material.dart';

import '../../fund/presentation/fund_offerings_page.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import 'special_data_pages.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 新股与募资：A 股申购 / 港股新股 / 基金募集统一入口。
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
          bottom: const AppTabBar(labels: ['A 股申购', '港股新股', '基金募集']),
        ),
        body: const MaxContentWidth(
          child: TabBarView(
            children: [IpoCalendarView(), HkIpoView(), FundOfferingsView()],
          ),
        ),
      ),
    );
  }
}
