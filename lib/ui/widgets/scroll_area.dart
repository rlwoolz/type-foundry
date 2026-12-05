import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

/// A screen's worth of content that scrolls up and down when it does not
/// fit: by finger, by mouse wheel, or by dragging with the mouse. A
/// scrollbar shows while there is more to see.
///
/// [builder] makes the scrolling widget (a ListView or
/// SingleChildScrollView) and must give it the controller it is handed.
class ScrollArea extends StatefulWidget {
  const ScrollArea({super.key, required this.builder});

  final Widget Function(BuildContext context, ScrollController controller)
      builder;

  @override
  State<ScrollArea> createState() => _ScrollAreaState();
}

class _ScrollAreaState extends State<ScrollArea> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      // Flutter scrolls by touch and wheel only; a mouse may drag too. The
      // scrollbar below replaces the platform's own.
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
        scrollbars: false,
      ),
      child: Scrollbar(
        controller: _controller,
        thumbVisibility: true,
        child: widget.builder(context, _controller),
      ),
    );
  }
}
