/// 设计 Token 统一出口。
///
/// 业务代码只允许 `import 'package:fenmark/shared/tokens/tokens.dart';`，
/// 不允许直接引用单个 token 文件，便于后续整体替换设计体系。
library;

export 'app_layout.dart';
export 'app_motion.dart';
export 'app_palette.dart';
export 'app_radius.dart';
export 'app_shadow.dart';
export 'app_spacing.dart';
export 'app_text_styles.dart';
