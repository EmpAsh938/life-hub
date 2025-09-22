import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'become_identity.dart';
import 'package:lifehub/shared/providers/become_provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:lifehub/core/theme/app_theme.dart';

class BecomeScreen extends ConsumerStatefulWidget {
  const BecomeScreen({super.key});

  @override
  ConsumerState<BecomeScreen> createState() => _BecomeScreenState();
}

class _BecomeScreenState extends ConsumerState<BecomeScreen> {
  final _identityController = TextEditingController();
  String? _selectedCategory;
  String? _selectedEmoji;
  static const int _pageSize = 20;
  int _visibleCount = _pageSize;
  bool _isLoadingMore = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _identityController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _loadMore() {
    if (_isLoadingMore) return;
    setState(() {
      _isLoadingMore = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() {
        _visibleCount += _pageSize;
        _isLoadingMore = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final identities = ref.watch(becomeIdentityProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Become')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What type of person do you want to become?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _identityController,
                    decoration: const InputDecoration(
                      labelText: 'Your ideal self (e.g. "I am disciplined")',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _selectedEmoji,
                  hint: const Text('Emoji'),
                  items:
                      const [
                            '💪',
                            '🧘',
                            '🧑‍🎓',
                            '🧑‍💻',
                            '🧑‍🏫',
                            '🧑‍🚀',
                            '🧑‍🍳',
                            '🧑‍🎨',
                            '🧑‍🔬',
                            '🧑‍🌾',
                            '🧑‍🚒',
                            '🧑‍⚖️',
                            '🧑‍✈️',
                            '🧑‍🔧',
                            '🧑‍🏭',
                            '🧑‍🎤',
                            '🧑‍🎳',
                            '🧑‍🦽',
                            '🧑‍🦯',
                            '🧑‍🦰',
                            '🧑‍🦱',
                            '🧑‍🦳',
                            '🧑‍🦲',
                            '🧑‍🍼',
                            '🧑‍🎄',
                            '🧑‍🚀',
                            '🧑‍🚒',
                            '🧑‍⚖️',
                            '🧑‍✈️',
                            '🧑‍🔧',
                            '🧑‍🏭',
                            '🧑‍🎤',
                            '🧑‍🎳',
                            '🧑‍🦽',
                            '🧑‍🦯',
                            '🧑‍🦰',
                            '🧑‍🦱',
                            '🧑‍🦳',
                            '🧑‍🦲',
                            '🧑‍🍼',
                            '🧑‍🎄',
                          ]
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                  onChanged: (val) => setState(() => _selectedEmoji = val),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add Identity'),
              onPressed: () {
                if (_identityController.text.isNotEmpty) {
                  ref
                      .read(becomeIdentityProvider.notifier)
                      .addIdentity(
                        BecomeIdentity(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          title: _identityController.text,
                          category: _selectedCategory,
                          emoji: _selectedEmoji,
                          createdAt: DateTime.now(),
                        ),
                      );
                  _identityController.clear();
                  _selectedEmoji = null;
                }
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Your Identities:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: identities.isEmpty
                  ? const Center(child: Text('No identities yet.'))
                  : ListView.builder(
                      controller: _scrollController,
                      itemCount:
                          identities.take(_visibleCount).length +
                          (identities.length > _visibleCount ? 1 : 0),
                      itemBuilder: (context, index) {
                        final visibleIdentities = identities
                            .take(_visibleCount)
                            .toList();
                        if (index == visibleIdentities.length) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final identity = visibleIdentities[index];
                        final today = DateTime.now();
                        final reflection = ref
                            .watch(becomeReflectionProvider.notifier)
                            .reflectionForIdentityOnDate(identity.id, today);
                        return GestureDetector(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(24),
                                ),
                              ),
                              builder: (context) {
                                return DraggableScrollableSheet(
                                  expand: false,
                                  initialChildSize: 0.55,
                                  minChildSize: 0.55,
                                  maxChildSize: 0.55,
                                  builder: (context, _) {
                                    return _BecomeDetailSheet(
                                      identity: identity,
                                    );
                                  },
                                );
                              },
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                              border: Border.all(
                                color: AppTheme.primaryColor.withOpacity(0.15),
                                width: 1.2,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Emoji
                                    Container(
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor
                                            .withOpacity(0.08),
                                        shape: BoxShape.circle,
                                      ),
                                      padding: const EdgeInsets.all(12),
                                      child: Text(
                                        identity.emoji ?? '🙂',
                                        style: const TextStyle(fontSize: 32),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  identity.title,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                              ),
                                              if (reflection != null)
                                                Tooltip(
                                                  message: 'Check-in complete',
                                                  child: Container(
                                                    margin:
                                                        const EdgeInsets.only(
                                                          left: 8,
                                                        ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          reflection.score == 1
                                                          ? AppTheme
                                                                .successColor
                                                                .withOpacity(
                                                                  0.15,
                                                                )
                                                          : reflection.score ==
                                                                0
                                                          ? AppTheme
                                                                .warningColor
                                                                .withOpacity(
                                                                  0.15,
                                                                )
                                                          : AppTheme.errorColor
                                                                .withOpacity(
                                                                  0.15,
                                                                ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      reflection.score == 1
                                                          ? '👍'
                                                          : reflection.score ==
                                                                0
                                                          ? '😐'
                                                          : '👎',
                                                      style: TextStyle(
                                                        fontSize: 18,
                                                        color:
                                                            reflection.score ==
                                                                1
                                                            ? AppTheme
                                                                  .successColor
                                                            : reflection
                                                                      .score ==
                                                                  0
                                                            ? AppTheme
                                                                  .warningColor
                                                            : AppTheme
                                                                  .errorColor,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (identity.category != null &&
                                              identity.category!.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4.0,
                                              ),
                                              child: Chip(
                                                label: Text(identity.category!),
                                                backgroundColor: AppTheme
                                                    .accentColor
                                                    .withOpacity(0.12),
                                                labelStyle: TextStyle(
                                                  color: AppTheme.accentColor,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 0,
                                                    ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                _ProgressTracker(identityId: identity.id),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.check_circle_outline,
                                      ),
                                      tooltip: 'Daily Check-In',
                                      color: AppTheme.primaryColor,
                                      onPressed: () async {
                                        final result = await showDialog<bool>(
                                          context: context,
                                          builder: (context) => _CheckInDialog(
                                            identityId: identity.id,
                                            fromDetailModal: true,
                                          ),
                                        );
                                        // Remove the following block to prevent navigation and modal after check-in
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      tooltip: 'Delete',
                                      color: AppTheme.errorColor,
                                      onPressed: () async {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            title: const Text(
                                              'Delete Identity',
                                            ),
                                            content: const Text(
                                              'Are you sure you want to delete this identity? This action cannot be undone.',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.of(
                                                  context,
                                                ).pop(false),
                                                child: const Text('Cancel'),
                                              ),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppTheme.errorColor,
                                                  foregroundColor: Colors.white,
                                                ),
                                                onPressed: () => Navigator.of(
                                                  context,
                                                ).pop(true),
                                                child: const Text('Delete'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          ref
                                              .read(
                                                becomeIdentityProvider.notifier,
                                              )
                                              .deleteIdentity(identity.id);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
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

class _CheckInDialog extends ConsumerStatefulWidget {
  final String identityId;
  final bool fromDetailModal;
  const _CheckInDialog({
    required this.identityId,
    this.fromDetailModal = false,
  });

  @override
  ConsumerState<_CheckInDialog> createState() => _CheckInDialogState();
}

class _CheckInDialogState extends ConsumerState<_CheckInDialog> {
  int? _score; // 1 = Yes, 0 = Kinda, -1 = No
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final existing = ref
        .read(becomeReflectionProvider.notifier)
        .reflectionForIdentityOnDate(widget.identityId, today);
    return AlertDialog(
      title: const Text('Daily Check-In'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Did you act like your ideal self today?'),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _CheckInEmojiButton(
                emoji: '👍',
                selected: _score == 1,
                onTap: () => setState(() => _score = 1),
              ),
              _CheckInEmojiButton(
                emoji: '😐',
                selected: _score == 0,
                onTap: () => setState(() => _score = 0),
              ),
              _CheckInEmojiButton(
                emoji: '👎',
                selected: _score == -1,
                onTap: () => setState(() => _score = -1),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'Add a note (optional)',
              border: OutlineInputBorder(),
            ),
            minLines: 1,
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _score == null
              ? null
              : () async {
                  final reflection = BecomeReflection(
                    id: '${widget.identityId}_${DateFormat('yyyy-MM-dd').format(today)}',
                    identityId: widget.identityId,
                    date: DateTime(today.year, today.month, today.day),
                    score: _score!,
                    note: _noteController.text.isNotEmpty
                        ? _noteController.text
                        : null,
                  );
                  await ref
                      .read(becomeReflectionProvider.notifier)
                      .addOrUpdateReflection(reflection);
                  if (widget.fromDetailModal) {
                    Navigator.of(context).pop(true); // Return true to parent
                  } else {
                    Navigator.of(context).pop();
                  }
                },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _CheckInEmojiButton extends StatelessWidget {
  final String emoji;
  final bool selected;
  final VoidCallback onTap;
  const _CheckInEmojiButton({
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Colors.grey,
            width: 2,
          ),
        ),
        child: Text(
          emoji,
          style: TextStyle(
            fontSize: 32,
            color: selected ? Theme.of(context).colorScheme.primary : null,
          ),
        ),
      ),
    );
  }
}

class _ProgressTracker extends ConsumerWidget {
  final String identityId;
  const _ProgressTracker({required this.identityId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reflections = ref
        .watch(becomeReflectionProvider)
        .where((r) => r.identityId == identityId)
        .toList();
    final now = DateTime.now();
    // Get last 7 days
    final days = List.generate(
      7,
      (i) => DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: 6 - i)),
    );
    // Map: date -> score
    Map<String, int?> dateToScore = {
      for (var d in days) DateFormat('yyyy-MM-dd').format(d): null,
    };
    for (final r in reflections) {
      final key = DateFormat('yyyy-MM-dd').format(r.date);
      if (dateToScore.containsKey(key)) {
        dateToScore[key] = r.score;
      }
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 2),
            child: Text(
              'Last 7 Days',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final d = days[i];
              final key = DateFormat('yyyy-MM-dd').format(d);
              final score = dateToScore[key];
              Color fillColor;
              String emoji;
              if (score == 1) {
                fillColor = AppTheme.successColor;
                emoji = '👍';
              } else if (score == 0) {
                fillColor = AppTheme.warningColor;
                emoji = '😐';
              } else if (score == -1) {
                fillColor = AppTheme.errorColor;
                emoji = '👎';
              } else {
                fillColor = Colors.grey.shade300;
                emoji = '';
              }
              return Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: fillColor.withOpacity(score == null ? 0.3 : 0.18),
                      border: Border.all(
                        color: fillColor.withOpacity(score == null ? 0.3 : 0.7),
                        width: 2,
                      ),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      emoji,
                      style: TextStyle(
                        fontSize: 18,
                        color: score == null ? Colors.grey : fillColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('E').format(d).substring(0, 1),
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _BecomeDetailSheet extends ConsumerStatefulWidget {
  final BecomeIdentity identity;
  const _BecomeDetailSheet({required this.identity});

  @override
  ConsumerState<_BecomeDetailSheet> createState() => _BecomeDetailSheetState();
}

class _BecomeDetailSheetState extends ConsumerState<_BecomeDetailSheet> {
  void _showCheckInDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) =>
          _CheckInDialog(identityId: widget.identity.id, fromDetailModal: true),
    );
    if (result == true) {
      setState(() {}); // Rebuild to show updated progress
    }
  }

  @override
  Widget build(BuildContext context) {
    final reflections = ref
        .watch(becomeReflectionProvider)
        .where((r) => r.identityId == widget.identity.id)
        .toList();
    return Padding(
      padding: MediaQuery.of(context).viewInsets.add(
        const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 5,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Text(
            widget.identity.emoji ?? '🙂',
            style: const TextStyle(fontSize: 48),
          ),
          const SizedBox(height: 8),
          Text(
            widget.identity.title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          if (widget.identity.category != null &&
              widget.identity.category!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Chip(
                label: Text(widget.identity.category!),
                backgroundColor: AppTheme.accentColor.withOpacity(0.12),
                labelStyle: TextStyle(
                  color: AppTheme.accentColor,
                  fontWeight: FontWeight.w500,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                visualDensity: VisualDensity.compact,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Created: ${DateFormat('yyyy-MM-dd').format(widget.identity.createdAt)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          _DetailedProgressBar(
            identityId: widget.identity.id,
            createdAt: widget.identity.createdAt,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Daily Check-In'),
            onPressed: _showCheckInDialog,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailedProgressBar extends ConsumerWidget {
  final String identityId;
  final DateTime createdAt;
  const _DetailedProgressBar({
    required this.identityId,
    required this.createdAt,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reflections = ref
        .watch(becomeReflectionProvider)
        .where((r) => r.identityId == identityId)
        .toList();
    final now = DateTime.now();
    // Show from createdAt to today
    final start = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final end = DateTime(now.year, now.month, now.day);
    final days = <DateTime>[];
    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      days.add(d);
    }
    Map<String, int?> dateToScore = {
      for (var d in days) DateFormat('yyyy-MM-dd').format(d): null,
    };
    for (final r in reflections) {
      final key = DateFormat('yyyy-MM-dd').format(r.date);
      if (dateToScore.containsKey(key)) {
        dateToScore[key] = r.score;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            'Progress Since Created',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 4),
            itemBuilder: (context, i) {
              final d = days[i];
              final key = DateFormat('yyyy-MM-dd').format(d);
              final score = dateToScore[key];
              Color fillColor;
              String emoji;
              if (score == 1) {
                fillColor = AppTheme.successColor;
                emoji = '👍';
              } else if (score == 0) {
                fillColor = AppTheme.warningColor;
                emoji = '😐';
              } else if (score == -1) {
                fillColor = AppTheme.errorColor;
                emoji = '👎';
              } else {
                fillColor = Colors.grey.shade300;
                emoji = '';
              }
              return Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: fillColor.withOpacity(score == null ? 0.3 : 0.18),
                      border: Border.all(
                        color: fillColor.withOpacity(score == null ? 0.3 : 0.7),
                        width: 1.5,
                      ),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      emoji,
                      style: TextStyle(
                        fontSize: 14,
                        color: score == null ? Colors.grey : fillColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('d').format(d),
                    style: const TextStyle(fontSize: 9, color: Colors.black54),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
