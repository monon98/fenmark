import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';
import '../data/constituents_repository.dart';
import '../data/instrument_repository.dart';
import '../data/quote_repository.dart';
import '../network/auth_interceptor.dart';
import '../network/hithink_client.dart';
import '../network/retry_interceptor.dart';
import '../storage/app_database.dart';
import '../storage/token_store.dart';

/// 全局依赖注入（Riverpod）。分层顺序：
/// `基础设施 → Repository → Controller → UI`（`docs/routing-and-state-management.md` §3）。

// -----------------------------------------------------------------------------
// 基础设施
// -----------------------------------------------------------------------------

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(() => database.close());
  return database;
});

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  ),
);

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => TokenStore(storage: ref.watch(secureStorageProvider)),
);

/// API Key 状态：`null` 表示未配置（路由守卫据此跳转 onboarding）。
class ApiTokenController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final store = ref.watch(tokenStoreProvider);
    final saved = await store.read();
    if (saved != null && saved.isNotEmpty) {
      return saved;
    }
    return TokenStore.devFallback();
  }

  Future<void> save(String token) async {
    final trimmed = token.trim();
    state = const AsyncValue<String?>.loading();
    state = await AsyncValue.guard(() async {
      await ref.read(tokenStoreProvider).write(trimmed);
      return trimmed;
    });
  }

  Future<void> clear() async {
    state = const AsyncValue<String?>.loading();
    state = await AsyncValue.guard(() async {
      await ref.read(tokenStoreProvider).clear();
      return null;
    });
  }

  /// 掩码后的 Key（设置页展示）。
  String? get masked {
    final token = state.valueOrNull;
    return token == null ? null : TokenStore.mask(token);
  }
}

final apiTokenControllerProvider =
    AsyncNotifierProvider<ApiTokenController, String?>(ApiTokenController.new);

final dioProvider = Provider<Dio>((ref) {
  // Key 首次导入或设置页更换时重建 Dio，让依赖客户端的 provider
  // 级联刷新，无需杀进程重启。
  ref.watch(apiTokenControllerProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      headers: const <String, String>{
        'Accept': 'application/json',
        'User-Agent': 'FinPulse/${AppConfig.appVersion} (flutter)',
      },
      responseType: ResponseType.json,
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      // 必须等待安全存储读取完成再发首个请求：冷启动时 market provider
      // 会立刻发起请求，若此时 valueOrNull 还是 null，服务端会返回
      // “Missing X-api-key” 且该错误会一直停留在页面上。
      tokenProvider: () async {
        try {
          return await ref.read(apiTokenControllerProvider.future);
        } on Object {
          return ref.read(apiTokenControllerProvider).valueOrNull;
        }
      },
    ),
  );
  dio.interceptors.add(RetryInterceptor(dio));
  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(requestBody: false, responseBody: false),
    );
  }
  return dio;
});

final hithinkClientProvider = Provider<HithinkFinanceClient>(
  (ref) => HithinkFinanceClient(dio: ref.watch(dioProvider)),
);

// -----------------------------------------------------------------------------
// Repository
// -----------------------------------------------------------------------------

final quoteRepositoryProvider = Provider<QuoteRepository>(
  (ref) => QuoteRepository(
    client: ref.watch(hithinkClientProvider),
    database: ref.watch(appDatabaseProvider),
  ),
);

final instrumentRepositoryProvider = Provider<InstrumentRepository>(
  (ref) => InstrumentRepository(
    client: ref.watch(hithinkClientProvider),
    database: ref.watch(appDatabaseProvider),
  ),
);

final constituentsRepositoryProvider = Provider<ConstituentsRepository>(
  (ref) => ConstituentsRepository(
    client: ref.watch(hithinkClientProvider),
    database: ref.watch(appDatabaseProvider),
  ),
);
