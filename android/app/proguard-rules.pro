# 正式版 R8 规则：Flutter 引擎与插件通过反射/通道调用，保留其入口。
# 应用自身代码不需要额外 keep；如后续接入依赖反射的 SDK，再在此追加。

-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# 插件：sqflite / flutter_secure_storage / path_provider 等由各自 consumer-rules 提供，
# 这里只兜底保留平台通道注册类。
-keep class com.monon98.finpulse.** { *; }
