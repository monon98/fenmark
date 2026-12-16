import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/features/market/application/special_data_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 固定返回 [data] 的集合竞价快照控制器，供 widget 测试替换 provider。
class StaticAuctionSnapshotController extends AuctionSnapshotController {
  StaticAuctionSnapshotController(this.data);

  final AuctionSnapshot data;

  @override
  Future<AuctionSnapshot> build(AuctionSnapshotQuery query) async => data;

  @override
  Future<void> refresh() async {
    state = AsyncData(data);
  }
}

/// 固定返回 [data] 的集合竞价基准控制器，供 widget 测试替换 provider。
class StaticAuctionBenchmarkController extends AuctionBenchmarkController {
  StaticAuctionBenchmarkController(this.data);

  final AuctionBenchmark data;

  @override
  Future<AuctionBenchmark> build(DateTime date) async => data;

  @override
  Future<void> refresh() async {
    state = AsyncData(data);
  }
}

/// 记录竞价快照/基准的构建与刷新调用，供自动刷新测试断言。
class AuctionRefreshRecorder {
  final List<String> snapshotBuildStages = <String>[];
  final List<DateTime> benchmarkBuildDates = <DateTime>[];
  final Map<String, int> snapshotRefreshes = <String, int>{};
  final Map<DateTime, int> benchmarkRefreshes = <DateTime, int>{};

  int get snapshotRefreshTotal =>
      snapshotRefreshes.values.fold(0, (sum, count) => sum + count);

  int get benchmarkRefreshTotal =>
      benchmarkRefreshes.values.fold(0, (sum, count) => sum + count);
}

/// 记录每次构建/刷新阶段的集合竞价快照控制器。
class RecordingAuctionSnapshotController extends AuctionSnapshotController {
  RecordingAuctionSnapshotController(this.data, this.recorder);

  final AuctionSnapshot data;
  final AuctionRefreshRecorder recorder;

  @override
  Future<AuctionSnapshot> build(AuctionSnapshotQuery query) async {
    recorder.snapshotBuildStages.add(query.stage);
    return data;
  }

  @override
  Future<void> refresh() async {
    recorder.snapshotRefreshes.update(
      arg.stage,
      (value) => value + 1,
      ifAbsent: () => 1,
    );
    state = AsyncData(data);
  }
}

/// 记录每次构建/刷新日期的集合竞价基准控制器。
class RecordingAuctionBenchmarkController extends AuctionBenchmarkController {
  RecordingAuctionBenchmarkController(this.data, this.recorder);

  final AuctionBenchmark data;
  final AuctionRefreshRecorder recorder;

  @override
  Future<AuctionBenchmark> build(DateTime date) async {
    recorder.benchmarkBuildDates.add(date);
    return data;
  }

  @override
  Future<void> refresh() async {
    recorder.benchmarkRefreshes.update(
      arg,
      (value) => value + 1,
      ifAbsent: () => 1,
    );
    state = AsyncData(data);
  }
}
