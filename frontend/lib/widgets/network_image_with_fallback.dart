import 'package:flutter/material.dart';
import '../services/api_service.dart';

class NetworkImageWithFallback extends StatelessWidget {
  static const List<String> _placeholderHosts = [
    'via.placeholder.com',
    'placehold.co',
  ];

  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;

  const NetworkImageWithFallback({
    Key? key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
  }) : super(key: key);

  String? get _normalizedImageUrl {
    final rawUrl = imageUrl?.trim();
    if (rawUrl == null || rawUrl.isEmpty) return null;

    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return _rewriteLocalImageHost(rawUrl);
    }
    if (rawUrl.startsWith('//')) return 'https:$rawUrl';

    final baseUrl = ApiService().dio.options.baseUrl;
    try {
      final baseUri = Uri.parse(baseUrl);
      final origin = baseUri.origin;
      var basePath = baseUri.path.replaceAll(RegExp(r'/+$'), '');
      // Remove '/api' suffix so '/uploads/..' resolves under project base path
      if (basePath.endsWith('/api')) basePath = basePath.substring(0, basePath.length - 4);
      final normalizedBasePath = basePath;
      final path = rawUrl.startsWith('/') ? rawUrl : '/$rawUrl';
      return '${origin}${normalizedBasePath}${path}';
    } catch (_) {
      return rawUrl;
    }
  }

  String _rewriteLocalImageHost(String url) {
    try {
      final uri = Uri.parse(url);
      final privateHost = uri.host;
      final isLocalStoragePath = uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'storage';
      final isPrivateIp = privateHost == 'localhost' || privateHost == '127.0.0.1' || privateHost.startsWith('192.168.') || privateHost.startsWith('10.') || privateHost.startsWith('172.');
      if (isPrivateIp && isLocalStoragePath) {
        final origin = 'https://mdrmarket-docker-production.up.railway.app';
        return '$origin${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
      }
    } catch (_) {
      // No-op: return original URL if parsing fails.
    }
    return url;
  }

  bool get _isPlaceholderUrl {
    final normalizedUrl = _normalizedImageUrl?.toLowerCase();
    if (normalizedUrl == null) return false;
    return _placeholderHosts.any((host) => normalizedUrl.contains(host));
  }

  @override
  Widget build(BuildContext context) {
    final normalizedUrl = _normalizedImageUrl;
    if (normalizedUrl == null || normalizedUrl.isEmpty || _isPlaceholderUrl) {
      return _buildFallbackWidget();
    }

    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: Image.network(
        normalizedUrl,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            width: width,
            height: height,
            child: placeholder ?? const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        },
        errorBuilder: (context, error, stackTrace) => _buildFallbackWidget(),
      ),
    );
  }

  Widget _buildFallbackWidget() {
    if (errorWidget != null) {
      return errorWidget!;
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: borderRadius ?? BorderRadius.zero,
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.storefront, size: 40, color: Colors.grey),
    );
  }
}
