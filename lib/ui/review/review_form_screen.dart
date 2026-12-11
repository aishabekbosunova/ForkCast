import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/extensions/context_extensions.dart';
import '../../core/widgets/async_state_view.dart';
import '../../domain/models/favorite.dart';
import 'rating_input.dart';
import 'review_form_notifier.dart';

/// Review form: `/meal/:id/review`. Edit mode when a review exists.
class ReviewFormScreen extends ConsumerWidget {
  const ReviewFormScreen({super.key, required this.mealId});

  final String mealId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(reviewFormNotifierProvider(mealId));
    return switch (data) {
      AsyncData(:final value) => _ReviewForm(mealId: mealId, data: value),
      _ => Scaffold(
        appBar: AppBar(title: const Text('Review')),
        body: AsyncStateView<ReviewFormData>(
          value: data,
          onRetry: () => ref.invalidate(reviewFormNotifierProvider(mealId)),
          data: (_) => const SizedBox.shrink(),
        ),
      ),
    };
  }
}

class _ReviewForm extends ConsumerStatefulWidget {
  const _ReviewForm({required this.mealId, required this.data});

  final String mealId;
  final ReviewFormData data;

  @override
  ConsumerState<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends ConsumerState<_ReviewForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _note;
  late int _rating;
  late DateTime _cookedOn;
  bool _dirty = false;
  bool _saving = false;

  Review? get _initial => widget.data.review;
  bool get _isEdit => _initial != null;

  ReviewFormNotifier get _notifier =>
      ref.read(reviewFormNotifierProvider(widget.mealId).notifier);

  @override
  void initState() {
    super.initState();
    _rating = _initial?.rating ?? 0;
    _cookedOn = _initial?.cookedOn ?? _notifier.today;
    _note = TextEditingController(text: _initial?.note ?? '')
      ..addListener(_markDirty);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _pickDate() async {
    final today = _notifier.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _cookedOn,
      firstDate: DateTime(today.year - 5),
      // A meal cannot be cooked in the future.
      lastDate: today,
      helpText: 'When did you cook it?',
    );
    if (picked != null && picked != _cookedOn) {
      setState(() {
        _cookedOn = picked;
        _dirty = true;
      });
    }
  }

  Future<void> _save() async {
    if (_rating == 0 || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await _notifier.save(
      Review(rating: _rating, cookedOn: _cookedOn, note: _note.text),
    );
    if (!mounted) return;
    setState(() => _dirty = false);
    context.showSnack(_isEdit ? 'Review updated' : 'Review saved');
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final confirmed = await _confirm(
      title: 'Delete review?',
      message:
          'The rating, date and note will be removed. '
          'The meal stays in your favorites.',
      action: 'Delete',
    );
    if (confirmed != true || !mounted) return;
    await _notifier.delete();
    if (!mounted) return;
    setState(() => _dirty = false);
    context.showSnack('Review deleted');
    Navigator.of(context).pop();
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String action,
    String cancel = 'Cancel',
  }) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );

  Future<void> _confirmDiscard() async {
    final discard = await _confirm(
      title: 'Discard changes?',
      message: 'Your changes to this review will be lost.',
      action: 'Discard',
      cancel: 'Keep editing',
    );
    if (discard == true && mounted) {
      setState(() => _dirty = false);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat.yMMMd().format(_cookedOn);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit review' : 'Review'),
          actions: [
            if (_isEdit)
              IconButton(
                tooltip: 'Delete review',
                icon: const Icon(Icons.delete_outline),
                onPressed: _saving ? null : _delete,
              ),
          ],
        ),
        body: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(widget.data.mealName, style: context.textStyles.titleLarge),
              const SizedBox(height: 16),
              Text('Your rating', style: context.textStyles.titleSmall),
              RatingInput(
                value: _rating,
                onChanged: (rating) => setState(() {
                  _rating = rating;
                  _dirty = true;
                }),
              ),
              if (_rating == 0)
                Text(
                  'Tap a star to rate',
                  style: context.textStyles.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: const Text('Cooked on'),
                subtitle: Text(date),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: _pickDate,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _note,
                minLines: 3,
                maxLines: 6,
                maxLength: Review.noteMaxLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'What would you change next time?',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                validator: validateReviewNote,
              ),
              const SizedBox(height: 16),
              // Disabled until a rating is chosen.
              FilledButton.icon(
                onPressed: (_rating == 0 || _saving) ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(_isEdit ? 'Save changes' : 'Save review'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
