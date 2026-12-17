import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/error/app_error.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/max_content_width.dart';

/// App 内网页容器（方案 B：WebView 内嵌）。
///
/// 用于没有正文接口、但给出 HTTP/HTTPS 链接的内容（快讯旧 id、专题页、
/// 个股新闻旧版页面）。页面内非 http(s) 协议（tel/mailto/自定义 scheme）
/// 交给系统处理，避免 WebView 白屏。
class WebPage extends StatefulWidget {
  const WebPage({super.key, required this.url, this.title});

  final String url;

  /// 顶栏标题；为空时展示本地化的「原文」。
  final String? title;

  @override
  State<WebPage> createState() => _WebPageState();
}

class _WebPageState extends State<WebPage> {
  late final WebViewController _controller;
  double _progress = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = progress / 100);
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame != true) return;
            setState(() => _failed = true);
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null || uri.scheme == 'http' || uri.scheme == 'https') {
              return NavigationDecision.navigate;
            }
            if (uri.scheme.isNotEmpty) {
              launchUrl(uri, mode: LaunchMode.externalApplication);
            }
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.tryParse(widget.url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          widget.title ?? L10n.current.newsOriginalPage,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: _openInBrowser,
            tooltip: L10n.current.newsOpenInBrowser,
            icon: const Icon(Icons.open_in_browser_outlined),
          ),
        ],
        bottom: _progress < 1 && !_failed
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(value: _progress, minHeight: 2),
              )
            : null,
      ),
      body: MaxContentWidth(
        child: _failed
            ? ErrorView(
                error: UnknownError(message: L10n.current.newsWebLoadFailed),
                onRetry: () {
                  setState(() => _failed = false);
                  _controller.reload();
                },
              )
            : WebViewWidget(controller: _controller),
      ),
    );
  }
}

/// 判断链接是否是可以直接加载的 HTTP/HTTPS 地址。
bool isHttpUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
}
