import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/empty_view.dart';
import '../../domain/models/shopping_item.dart';
import 'shopping_item_form_notifier.dart';

/// Create (`/shopping/edit`) or edit (`/shopping/edit/:itemId`) an item.
class ShoppingItemFormScreen extends ConsumerWidget {
  const ShoppingItemFormScreen({super.key, this.itemId});

  final int? itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEdit = itemId != null;
    final item = ref.watch(shoppingItemFormNotifierProvider(itemId));
    final title = Text(isEdit ? 'Edit item' : 'New item');

    final view = AsyncStateView<ShoppingItem?>(
      value: item,
      onRetry: () => ref.invalidate(shoppingItemFormNotifierProvider(itemId)),
      // Edit mode and the item is gone (deleted in another place).
      isEmpty: (item) => isEdit && item == null,
      empty: EmptyView(
        icon: Icons.remove_shopping_cart_outlined,
        message: 'This item no longer exists',
        actionLabel: 'Back',
        onAction: () => Navigator.of(context).maybePop(),
      ),
      data: (item) => _ItemForm(itemId: itemId, initial: item, title: title),
    );
    // The form brings its own Scaffold; the other states get a plain one
    // with Back.
    final showsForm = item.hasValue && (!isEdit || item.value != null);
    return showsForm
        ? view
        : Scaffold(
            appBar: AppBar(title: title),
            body: view,
          );
  }
}

class _ItemForm extends ConsumerStatefulWidget {
  const _ItemForm({
    required this.itemId,
    required this.initial,
    required this.title,
  });

  final int? itemId;
  final ShoppingItem? initial;
  final Widget title;

  @override
  ConsumerState<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends ConsumerState<_ItemForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _measure;
  bool _dirty = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name ?? '');
    _measure = TextEditingController(text: widget.initial?.measure ?? '');
    for (final c in [_name, _measure]) {
      c.addListener(_updateDirty);
    }
  }

  void _updateDirty() {
    final dirty =
        _name.text != (widget.initial?.name ?? '') ||
        _measure.text != (widget.initial?.measure ?? '');
    if (dirty != _dirty) setState(() => _dirty = dirty);
  }

  @override
  void dispose() {
    _name.dispose();
    _measure.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await ref
        .read(shoppingItemFormNotifierProvider(widget.itemId).notifier)
        .save(name: _name.text, measure: _measure.text);
    if (!mounted) return;
    // Saved: nothing to discard any more.
    setState(() {
      _saving = false;
      _dirty = false;
    });
    context.showSnack(widget.itemId == null ? 'Item added' : 'Item saved');
    Navigator.of(context).pop();
  }

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('What you typed will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      setState(() => _dirty = false);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(title: widget.title),
        body: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                autofocus: widget.itemId == null,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                maxLength: shoppingNameMaxLength,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'e.g. Tomatoes',
                  border: OutlineInputBorder(),
                ),
                validator: validateShoppingName,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _measure,
                textInputAction: TextInputAction.done,
                maxLength: shoppingMeasureMaxLength,
                decoration: const InputDecoration(
                  labelText: 'Quantity (optional)',
                  hintText: 'e.g. 2 pcs',
                  border: OutlineInputBorder(),
                ),
                validator: validateShoppingMeasure,
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(widget.itemId == null ? 'Add item' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
