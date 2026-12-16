import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/shared/tokens/tokens.dart';
import 'package:fenmark/shared/widgets/option_sheet.dart';
import 'package:fenmark/shared/widgets/quote_widgets.dart';
import 'package:fenmark/shared/widgets/state_views.dart';

void main() {
  test('排版 Token 数值与 ui-design-spec §2.6 一致', () {
    expect(AppTextStyles.display.fontSize, AppTextStyles.displaySize);
    expect(AppTextStyles.displaySize, 22);
    expect(AppTextStyles.display.fontWeight, FontWeight.w700);
    expect(AppTextStyles.titleSize, 18);
    expect(AppTextStyles.title.fontWeight, FontWeight.w700);
    expect(AppTextStyles.sheetTitleSize, 18);
    expect(AppTextStyles.sheetTitle.fontWeight, FontWeight.w600);
    expect(AppTextStyles.sectionSize, 16);
    expect(AppTextStyles.section.fontWeight, FontWeight.w600);
    expect(AppTextStyles.sectionLabelSize, 14);
    expect(AppTextStyles.sectionLabel.fontWeight, FontWeight.w600);
    expect(AppTextStyles.bodySize, 14);
    expect(AppTextStyles.body.fontWeight, FontWeight.w400);
    expect(AppTextStyles.labelSize, 13);
    expect(AppTextStyles.label.fontWeight, FontWeight.w400);
    expect(AppTextStyles.captionSize, 12);
    expect(AppTextStyles.caption.fontWeight, FontWeight.w400);
    expect(AppTextStyles.microSize, 11);
    expect(AppTextStyles.micro.fontWeight, FontWeight.w500);
    expect(AppTextStyles.micro.fontSize, AppTextStyles.microSize);
  });

  testWidgets('信息行 / 选项字段使用 label 与 body w500 Token', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              const InfoRow(label: '今开', value: '10.00'),
              OptionField<String>(
                label: '周期',
                valueLabel: '日K',
                items: const [OptionItem<String>(value: '日K', label: '日K线')],
                selected: '日K',
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );

    final infoLabel = tester.widget<Text>(find.text('今开'));
    expect(infoLabel.style?.fontSize, AppTextStyles.labelSize);
    final infoValue = tester.widget<Text>(find.text('10.00'));
    expect(infoValue.style?.fontSize, AppTextStyles.bodySize);
    expect(infoValue.style?.fontWeight, FontWeight.w500);
    expect(
      infoValue.style?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );

    final fieldLabel = tester.widget<Text>(find.text('周期'));
    expect(fieldLabel.style?.fontSize, AppTextStyles.labelSize);
    final fieldValue = tester.widget<Text>(find.text('日K'));
    expect(fieldValue.style?.fontWeight, FontWeight.w500);
    expect(fieldValue.style?.fontSize, AppTextStyles.bodySize);
  });

  testWidgets('卡片标题使用 section Token，空状态标题使用 section Token', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              SectionCard(title: '核心指标', child: Text('内容')),
              Expanded(child: EmptyView(title: '暂无数据')),
            ],
          ),
        ),
      ),
    );
    final cardTitle = tester.widget<Text>(find.text('核心指标'));
    expect(cardTitle.style?.fontSize, AppTextStyles.sectionSize);
    expect(cardTitle.style?.fontWeight, FontWeight.w600);
    final emptyTitle = tester.widget<Text>(find.text('暂无数据'));
    expect(emptyTitle.style?.fontSize, AppTextStyles.sectionSize);
    expect(emptyTitle.style?.fontWeight, FontWeight.w600);
  });
}
