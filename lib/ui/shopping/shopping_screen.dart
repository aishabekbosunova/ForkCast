import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/empty_view.dart';
import '../../domain/models/shopping_item.dart';
import 'shopping_notifier.dart';

/// One row of the flattened list: a group header or an item.
sealed class _Row {}

final class _Header extends _Row {
  _Header(this.group);
  final ShoppingGroup group;
}

final class _Item extends _Row {
  _Item(this.item);
  final ShoppingItem item;
}

class ShoppingScreen extends ConsumerWidget {
  const ShoppingScreen({super.key});

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear bought items?'),
        content: const Text('Checked items will be removed from the list.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final removed = await ref
        .read(shoppingNotifierProvider.notifier)
        .clearBought();
    if (context.mounted) {
      context.showSnack('Removed $removed ${removed == 1 ? 'item' : 'items'}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shoppingNotifierProvider);
    final notifier = ref.read(shoppingNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping list'),
        actions: [
          IconButton(
            tooltip: 'Clear bought',
            icon: const Icon(Icons.remove_done),
            onPressed: notifier.hasBought
                ? () => _confirmClear(context, ref)
                : null,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add item',
        onPressed: () => context.go(Routes.newShoppingItem),
        child: const Icon(Icons.add),
      ),
      body: AsyncStateView<List<ShoppingGroup>>(
        value: state,
        isEmpty: (groups) => groups.isEmpty,
        empty: const EmptyView(
          icon: Icons.shopping_cart_outlined,
          message: 'Your shopping list is empty',
        ),
        data: (groups) {
          final rows = <_Row>[
            for (final group in groups) ...[
              _Header(group),
              for (final item in group.items) _Item(item),
            ],
          ];
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: rows.length,
            itemBuilder: (context, index) => switch (rows[index]) {
              _Header(:final group) => _GroupHeader(group: group),
              _Item(:final item) => _ItemTile(item: item, notifier: notifier),
            },
          );
        },
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group});

  final ShoppingGroup group;

  @override
  Widget build(BuildContext context) {
    final mealId = group.mealId;
    return Semantics(
      header: true,
      child: InkWell(
        onTap: mealId == null ? null : () => context.push(Routes.meal(mealId)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            group.title,
            style: context.textStyles.titleSmall?.copyWith(
              color: context.colors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item, required this.notifier});

  final ShoppingItem item;
  final ShoppingNotifier notifier;

  Future<void> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final undo = await notifier.delete(item.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted ${item.name}'),
          action: SnackBarAction(label: 'Undo', onPressed: undo),
          // Undo is offered for the usual 4 seconds, then the bar closes.
          persist: false,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    return Dismissible(
      key: ValueKey('shopping-${item.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: context.colors.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(
          Icons.delete_outline,
          color: context.colors.onErrorContainer,
          semanticLabel: 'Delete',
        ),
      ),
      onDismissed: (_) => _delete(context),
      // A bought item fades to a muted background and is struck through.
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        color: item.isChecked
            ? context.colors.surfaceContainerHighest
            : context.colors.surface,
        // Its own transparent Material, so the tap ripple is drawn above
        // the animated background instead of under it.
        child: Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            value: item.isChecked,
            onChanged: (checked) =>
                notifier.setChecked(item.id, checked ?? false),
            title: Text(
              item.name,
              style: item.isChecked
                  ? TextStyle(
                      decoration: TextDecoration.lineThrough,
                      color: muted,
                    )
                  : null,
            ),
            subtitle: item.measure == null ? null : Text(item.measure!),
            secondary: IconButton(
              tooltip: 'Edit ${item.name}',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.go(Routes.editShoppingItem(item.id)),
            ),
          ),
        ),
      ),
    );
  }
}
