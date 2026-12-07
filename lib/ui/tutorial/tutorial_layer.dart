import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:material_ui/material_ui.dart';

import 'tutorial.dart';
import 'tutorial_director.dart';
import 'tutorial_overlay.dart';

/// Names of the parts of the screen a tutorial step can point at
/// ([TutorialTarget] ids, used in tutorial.json).
abstract final class TutorialIds {
  static const topBarHp = 'topBar.hp';
  static const shopLetters = 'shop.letters';
  static String shopSlot(int i) => 'shop.slot.$i';
  static const shopItem = 'shop.item';
  static const shopBag = 'shop.bag';
  static const shopTray = 'shop.tray';
  static const shopCoins = 'shop.coins';
  static const shopIncome = 'shop.income';
  static const shopReroll = 'shop.reroll';
  static const shopLock = 'shop.lock';
  static const shopSell = 'shop.sell';
  static const shopDraw = 'shop.draw';
  static const spellArea = 'spell.area';
  static const spellScore = 'spell.score';
  static const spellButtons = 'spell.buttons';
  static const spellPlay = 'spell.play';
  static const showdownWords = 'showdown.words';
  static const showdownResult = 'showdown.result';
  static const showdownHp = 'showdown.hp';

  /// The lines saying how the tapped showdown tile scored.
  static const showdownTile = 'showdown.tile';
  static const showdownNext = 'showdown.next';
  static const draftItems = 'draft.items';
  static const draftTake = 'draft.take';
  static const dialogConfirm = 'dialog.confirm';
  static const dialogCancel = 'dialog.cancel';

  /// A dialog's title and text: the tutorial's text box keeps off them.
  static const dialogTitle = 'dialog.title';
  static const dialogBody = 'dialog.body';

  /// Targets in a dialog: while one is showing, only dialog targets light
  /// up.
  static const dialogPrefix = 'dialog.';
}

/// Sits above every screen and dialog. While a tutorial runs (see
/// [attach]) it dims the screen around the parts the current step points
/// at and shows the step's text.
class TutorialLayer extends StatefulWidget {
  const TutorialLayer({super.key, required this.child});

  final Widget child;

  /// The layer above [context], if the app has one.
  static TutorialLayerState? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LayerScope>()?.state;

  /// The step a running tutorial is on, if any (for use outside build).
  static TutorialStep? stepOf(BuildContext context) => context
      .getInheritedWidgetOfExactType<_LayerScope>()
      ?.state
      .director
      .value
      ?.step;

  /// Whether a key may act on the parts [ids] name: always outside a
  /// tutorial. In one, only where a tap would reach them: the step points
  /// at one of them and does not wait for Next, or the step is hidden.
  static bool keyAllowed(BuildContext context, List<String> ids) {
    final step = stepOf(context);
    return step == null ||
        step.hidden ||
        (!step.waitsForButton && ids.any(step.targets.contains));
  }

  /// Tells a running tutorial that [event] happened (see [TutorialEvents]).
  static void signal(BuildContext context, String event) => context
      .getInheritedWidgetOfExactType<_LayerScope>()
      ?.state
      .director
      .value
      ?.event(event);

  @override
  State<TutorialLayer> createState() => TutorialLayerState();
}

class TutorialLayerState extends State<TutorialLayer> {
  /// The running tutorial, if any.
  final director = ValueNotifier<TutorialDirector?>(null);

  final Map<String, List<BuildContext>> _targets = {};

  VoidCallback? _afterFrame;

  @override
  void initState() {
    super.initState();
    // Targets move without telling anyone (screens fade in, tiles pop in,
    // dialogs open), so the overlay looks again after every frame the app
    // draws anyway. No frame is drawn just for this.
    SchedulerBinding.instance.addPersistentFrameCallback((_) {
      if (!mounted || _afterFrame == null) return;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _afterFrame?.call();
      });
    });
  }

  /// Calls [f] after each frame is drawn (null: stop).
  void followFrames(VoidCallback? f) => _afterFrame = f;

  /// Shows [d]'s steps until it finishes or [detach] is called.
  void attach(TutorialDirector d) => director.value = d;

  void detach(TutorialDirector d) {
    if (mounted && director.value == d) director.value = null;
  }

  void _register(String id, BuildContext context) =>
      (_targets[id] ??= []).add(context);

  void _unregister(String id, BuildContext context) {
    final list = _targets[id];
    list?.remove(context);
    if (list != null && list.isEmpty) _targets.remove(id);
  }

  /// The target [id] that is showing (the newest, if several are), or null.
  BuildContext? _showing(String id) {
    for (final c in (_targets[id] ?? const <BuildContext>[]).reversed) {
      final box = c.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) return c;
    }
    return null;
  }

  /// Where target [id] is on screen, in this layer's coordinates, or null
  /// if it is not showing.
  Rect? rectOf(String id) {
    final layer = context.findRenderObject();
    if (layer is! RenderBox || !layer.hasSize) return null;
    final box = _showing(id)?.findRenderObject();
    if (box is! RenderBox) return null;
    final topLeft = layer.globalToLocal(box.localToGlobal(Offset.zero));
    return topLeft & box.size;
  }

  /// The sides of target [id] that have their own room to the ring (see
  /// [TutorialTarget.room]).
  Map<AxisDirection, String> roomOf(String id) {
    final target = _showing(id)?.widget;
    return target is TutorialTarget ? target.room : const {};
  }

  @override
  void dispose() {
    director.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _LayerScope(
        state: this,
        child: Stack(
          children: [
            widget.child,
            Positioned.fill(
              child: ValueListenableBuilder<TutorialDirector?>(
                valueListenable: director,
                builder: (context, d, _) => d == null
                    ? const SizedBox.shrink()
                    : TutorialOverlay(director: d, layer: this),
              ),
            ),
          ],
        ),
      );
}

class _LayerScope extends InheritedWidget {
  const _LayerScope({required this.state, required super.child});

  final TutorialLayerState state;

  @override
  bool updateShouldNotify(_LayerScope old) => old.state != state;
}

/// A part of the screen a tutorial step can point at. Shows [child] as it
/// is; while it is on screen the tutorial knows where it is.
class TutorialTarget extends StatefulWidget {
  const TutorialTarget({
    super.key,
    required this.id,
    required this.child,
    this.room = const {},
  });

  final String id;
  final Widget child;

  /// The tutorial lights this part up with some room round it
  /// (`tutorialHolePad`) and a ring at the edge of that room. Where
  /// something else stands close on a side, the ring would run through it:
  /// name the side here with the theme size for the room it gets instead,
  /// [tight] or [close].
  final Map<AxisDirection, String> room;

  /// No room: the ring keeps to the part's own edge (a text right against
  /// it).
  static const tight = 'tutorialHolePadTight';

  /// Room for the ring only (the next tile, with its price coin).
  static const close = 'tutorialHolePadClose';

  @override
  State<TutorialTarget> createState() => _TutorialTargetState();
}

class _TutorialTargetState extends State<TutorialTarget> {
  TutorialLayerState? _layer;
  String? _id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attach(TutorialLayer.of(context), widget.id);
  }

  @override
  void didUpdateWidget(TutorialTarget old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _attach(_layer, widget.id);
  }

  void _attach(TutorialLayerState? layer, String id) {
    if (layer == _layer && id == _id) return;
    if (_id != null) _layer?._unregister(_id!, context);
    _layer = layer;
    _id = id;
    layer?._register(id, context);
  }

  @override
  void dispose() {
    if (_id != null) _layer?._unregister(_id!, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
