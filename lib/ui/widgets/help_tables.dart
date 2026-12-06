import 'package:material_ui/material_ui.dart';

import '../../engine/item.dart';
import '../../engine/tile.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import 'confirm_dialog.dart';
import 'game_button.dart';
import 'item_tile.dart';
import 'tile_view.dart';

/// Opens one of How to play's lookup tables as a dialog: every letter,
/// every round or every item, with the numbers of [tuning].
Future<void> showHelpTable(
  BuildContext context,
  HelpTable table, {
  required Tuning tuning,
  required List<ItemDef> items,
}) =>
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final layout = GameLayout.of(ctx);
        final pad = layout.px('padding');
        return GameDialog(
          key: ValueKey('help-table-${table.name}'),
          width: layout.px('overlayPanelWidth') + pad + pad,
          title: GameDialog.titleText(ctx, Strings.helpTableTitle(table)),
          content: switch (table) {
            HelpTable.letters => LettersTable(tuning: tuning),
            HelpTable.rounds => RoundsTable(tuning: tuning),
            HelpTable.items => ItemsTable(tuning: tuning, items: items),
          },
          actions: [
            GameButton(
              label: Strings.close,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        );
      },
    );

/// A table in the dialogs' text style: a muted header row, a thin line
/// between rows, and notes in small text under it. [flex] gives the columns
/// that share the spare width (the others are as wide as their content).
class _HelpGrid extends StatelessWidget {
  const _HelpGrid({
    required this.headers,
    required this.rows,
    this.flex = const {},
    this.notes = const [],
    this.centreNumbers = false,
  });

  final List<String> headers;
  final List<List<Widget>> rows;
  final Map<int, double> flex;
  final List<String> notes;

  /// Whether every column but the first sits in the middle (numbers).
  final bool centreNumbers;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final gap = layout.px('tileGap');
    final line = BorderSide(
        color: theme.color('divider'), width: layout.px('dividerLine'));
    bool centred(int column) => centreNumbers && column > 0;
    Widget cell(int column, Widget child) => Padding(
          // Rows stand close, so a long table needs little scrolling.
          padding: EdgeInsets.symmetric(horizontal: gap, vertical: gap / 2),
          child: centred(column) ? Center(child: child) : child,
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          columnWidths: {
            for (final e in flex.entries) e.key: FlexColumnWidth(e.value),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: TableBorder(horizontalInside: line),
          children: [
            TableRow(children: [
              for (final (i, h) in headers.indexed)
                cell(
                  i,
                  Text(h,
                      textAlign: centred(i) ? TextAlign.center : null,
                      style: layout.textStyle('smallText', theme.textMuted,
                          weight: FontWeight.bold)),
                ),
            ]),
            for (final row in rows)
              TableRow(children: [
                for (final (i, w) in row.indexed) cell(i, w),
              ]),
          ],
        ),
        for (final note in notes)
          Padding(
            padding: EdgeInsets.only(top: gap),
            child: Text(note,
                style: layout.textStyle('smallText', theme.textMuted)),
          ),
      ],
    );
  }
}

Widget _text(BuildContext context, String text, {bool bold = false}) => Text(
      text,
      style: GameLayout.of(context).textStyle(
          'dialogText', context.gameTheme.text,
          weight: bold ? FontWeight.bold : null),
    );

/// Every letter of the shop by rarity: its tiles, price, points and copies
/// in the shared supply.
class LettersTable extends StatelessWidget {
  const LettersTable({super.key, required this.tuning});

  final Tuning tuning;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final t = tuning;
    final size = layout.px('helpTile');
    final gap = layout.px('tileGap');
    return _HelpGrid(
      headers: Strings.lettersTableHeaders,
      flex: const {0: 1.0},
      centreNumbers: true,
      rows: [
        for (final (i, r) in t.rarities.indexed)
          [
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final letter in r.letters.split(''))
                  TileView.forTile(
                      Tile(
                          id: 0,
                          letter: letter,
                          kind: TileKind.shop,
                          rarity: i),
                      t,
                      key: ValueKey('help-letter-$letter'),
                      size: size,
                      showSlots: false),
              ],
            ),
            _text(context, Strings.coinCount(r.cost)),
            _text(context, Strings.pointCount(r.baseValue)),
            _text(context, '${r.poolCopies}'),
          ],
      ],
      notes: Strings.lettersTableNotes(t),
    );
  }
}

/// One line of [RoundsTable]: the rounds from [from] to [to] (null: and
/// every later round), which share these numbers.
typedef RoundsRow = ({int from, int? to, int coins, int damage, List<int> odds});

/// The numbers that change with the round, with rounds that share them on
/// one line: coins received, HP the loser loses, and the share of shop
/// letters of each rarity (in percent). The last line stands for every
/// later round.
List<RoundsRow> roundsRows(Tuning t) {
  // The first round after every schedule has run out.
  final last = [
        t.stipendByRound.length,
        t.damageByRound.length,
        t.shopOdds.last.fromRound,
      ].reduce((a, b) => a > b ? a : b) +
      (t.damageGrowthAfterSchedule > 0 ? 1 : 0);
  final rows = <RoundsRow>[];
  for (var r = 1; r <= last; r++) {
    final row = (
      from: r,
      to: r == last ? null : r,
      coins: t.stipendForRound(r),
      damage: t.damageForRound(r),
      odds: t.shopPercentForRound(r),
    );
    final before = rows.isEmpty ? null : rows.last;
    final same = before != null &&
        before.coins == row.coins &&
        before.damage == row.damage &&
        '${before.odds}' == '${row.odds}';
    if (same) {
      rows[rows.length - 1] = (
        from: before.from,
        to: row.to,
        coins: row.coins,
        damage: row.damage,
        odds: row.odds,
      );
    } else {
      rows.add(row);
    }
  }
  return rows;
}

/// Round by round: coins, HP lost and how often the shop offers a letter
/// of each price.
class RoundsTable extends StatelessWidget {
  const RoundsTable({super.key, required this.tuning});

  final Tuning tuning;

  @override
  Widget build(BuildContext context) {
    final t = tuning;
    final rows = roundsRows(t);
    final headers = Strings.roundsTableHeaders(t);
    return _HelpGrid(
      headers: headers,
      centreNumbers: true,
      // The round's column is as wide as its longest label; the numbers
      // share the rest evenly.
      flex: {for (var i = 1; i < headers.length; i++) i: 1.0},
      rows: [
        for (final r in rows)
          [
            _text(context, Strings.roundsLabel(r.from, r.to), bold: true),
            _text(context, '${r.coins}'),
            _text(
                context,
                r.to == null && t.damageGrowthAfterSchedule > 0
                    ? Strings.fromAmount(r.damage)
                    : '${r.damage}'),
            for (final share in r.odds)
              _text(context, Strings.percent(share)),
          ],
      ],
      notes: Strings.roundsTableNotes(t),
    );
  }
}

/// [items] in the order of their names on screen, A to Z, so a player can
/// find one by name.
List<ItemDef> itemsByName(List<ItemDef> items) => [...items]..sort((a, b) =>
    Strings.itemName(a.id)
        .toLowerCase()
        .compareTo(Strings.itemName(b.id).toLowerCase()));

/// Every item in the game, A to Z: its picture, name and what it does.
class ItemsTable extends StatelessWidget {
  const ItemsTable({super.key, required this.tuning, required this.items});

  final Tuning tuning;
  final List<ItemDef> items;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    return _HelpGrid(
      headers: Strings.itemsTableHeaders,
      flex: const {2: 1.0},
      rows: [
        for (final d in itemsByName(items))
          [
            ItemTile(
                key: ValueKey('help-item-${d.id}'),
                itemId: d.id,
                size: layout.px('helpTile'),
                explain: false),
            _text(context, Strings.itemName(d.id), bold: true),
            _text(context, Strings.itemText(d, t: tuning)),
          ],
      ],
    );
  }
}
