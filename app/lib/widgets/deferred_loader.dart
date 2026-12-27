import 'package:flutter/cupertino.dart';

/// Lightweight deferred-import wrapper that splits heavy screens and data
/// modules out of the initial web JS/Wasm bundle and mounts them seamlessly.
class DeferredLoader extends StatefulWidget {
  const DeferredLoader({
    super.key,
    required this.loadLibrary,
    required this.builder,
    this.placeholder,
  });

  final Future<void> Function() loadLibrary;
  final Widget Function() builder;
  final Widget? placeholder;

  @override
  State<DeferredLoader> createState() => _DeferredLoaderState();
}

class _DeferredLoaderState extends State<DeferredLoader> {
  late Future<void> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.loadLibrary().whenComplete(() {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('DeferredLoadError: ${snapshot.error}');
        }
        if (snapshot.connectionState == ConnectionState.done) {
          return widget.builder();
        }
        return widget.placeholder ??
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CupertinoActivityIndicator(radius: 12),
              ),
            );
      },
    );
  }
}
