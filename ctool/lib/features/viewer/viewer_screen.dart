import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';

/// DOC-16, minimal: scroll through pages, pinch or double tap to zoom.
class ViewerScreen extends ConsumerStatefulWidget {
  const ViewerScreen({super.key, required this.path, required this.name, this.pages});

  final String path, name;

  /// Page count for PDFs when known; looked up otherwise. Null for pictures.
  final int? pages;

  @override
  ConsumerState<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends ConsumerState<ViewerScreen> {
  final _zoom = TransformationController();
  final _scroll = ScrollController();
  final _page = ValueNotifier(1);
  late final Future<int> _count = _load();
  Offset _tap = Offset.zero;
  bool _zoomed = false;

  bool get _pdf => widget.name.toLowerCase().endsWith('.pdf');

  Future<int> _load() async {
    if (!_pdf) return 1;
    if (widget.pages case final known?) return known;
    final file = await ref.read(engineProvider).probe(widget.path);
    if (file.error case final code?) throw EngineError(code, widget.name);
    return file.pages ?? 0;
  }

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() {
      final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.02;
      if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
    });
  }

  @override
  void dispose() {
    _zoom.dispose();
    _scroll.dispose();
    _page.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_zoomed) {
      _zoom.value = Matrix4.identity();
    } else {
      _zoom.value = Matrix4.identity()
        ..translateByDouble(-_tap.dx * 1.5, -_tap.dy * 1.5, 0, 1)
        ..scaleByDouble(2.5, 2.5, 1, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final width = (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context) * 1.4).clamp(600, 2000).toInt();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
              child: Row(
                children: [
                  RoundIcon(icon: Icons.arrow_back_rounded, label: l.back, onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.titleMedium),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder(
                future: _count,
                builder: (context, snap) {
                  if (snap.hasError || snap.data == 0) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Notice(switch (snap.error) {
                          final EngineError e => e.message(l),
                          _ => l.viewerError,
                        }),
                      ),
                    );
                  }
                  if (!snap.hasData) return Center(child: CircularProgressIndicator(semanticsLabel: l.opening));
                  final count = snap.data!;
                  return Stack(
                    children: [
                      GestureDetector(
                        onDoubleTapDown: (d) => _tap = d.localPosition,
                        onDoubleTap: _toggleZoom,
                        child: InteractiveViewer(
                          transformationController: _zoom,
                          maxScale: 6,
                          panEnabled: _zoomed || !_pdf,
                          child: _pdf
                              ? NotificationListener<ScrollNotification>(
                                  onNotification: (n) {
                                    final max = n.metrics.maxScrollExtent;
                                    if (max > 0) {
                                      _page.value = (n.metrics.pixels / max * (count - 1)).round().clamp(0, count - 1) + 1;
                                    }
                                    return false;
                                  },
                                  child: ListView.builder(
                                    controller: _scroll,
                                    physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                                    padding: EdgeInsets.fromLTRB(12, 4, 12, 24 + MediaQuery.paddingOf(context).bottom),
                                    itemCount: count,
                                    itemBuilder: (context, i) => Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: Semantics(
                                        label: l.pageN(i + 1),
                                        image: true,
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(minHeight: 220),
                                          child: Preview(widget.path, page: i, width: width, fit: BoxFit.fitWidth),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Preview(widget.path, width: width, fit: BoxFit.contain),
                                ),
                        ),
                      ),
                      if (count > 1)
                        Positioned(
                          right: 16,
                          bottom: 16 + MediaQuery.paddingOf(context).bottom,
                          child: ExcludeSemantics(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(color: Hue.sun, borderRadius: BorderRadius.circular(12)),
                              child: ValueListenableBuilder(
                                valueListenable: _page,
                                builder: (_, page, _) =>
                                    Text('$page / $count', style: context.type.labelLarge!.copyWith(color: Hue.ink)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
