import 'package:fenmark/features/news/application/news_providers.dart';
import 'package:fenmark/features/news/data/news_marks_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 资讯已读 / 收藏的内存实现，避免 widget 测试触发真实的 sqflite 读写。
class FakeNewsMarksController extends NewsMarksController {
  @override
  Future<NewsMarks> build() async => const NewsMarks();

  @override
  Future<void> markRead(String id) async {
    final current = state.valueOrNull ?? const NewsMarks();
    if (id.isEmpty || current.isRead(id)) return;
    state = AsyncData(
      current.copyWith(readIds: <String>{...current.readIds, id}),
    );
  }

  @override
  Future<void> toggleFavorite(String id) async {
    final current = state.valueOrNull ?? const NewsMarks();
    final favorites = <String>{...current.favoriteIds};
    if (!favorites.remove(id)) favorites.add(id);
    state = AsyncData(current.copyWith(favoriteIds: favorites));
  }
}
