import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/shared/providers/journal_provider.dart';
import 'package:lifehub/shared/models/journal_entry.dart';
import 'package:lifehub/core/constants/app_constants.dart';
import 'package:lifehub/shared/widgets/custom_filter_chip.dart';
import 'package:lifehub/shared/widgets/global_app_bar.dart';
import 'package:lifehub/shared/widgets/custom_dialog.dart';
import 'package:intl/intl.dart';
import 'package:lifehub/shared/widgets/global_popup_menu.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lifehub/core/theme/app_theme.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  String? _selectedTag;
  static const int _pageSize = 20;
  int _visibleEntryCount = _pageSize;
  bool _isLoadingMore = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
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
        _visibleEntryCount += _pageSize;
        _isLoadingMore = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final allEntries = ref.watch(journalProvider);
    final filteredEntries = (_selectedTag == null || _selectedTag == 'all')
        ? allEntries
        : allEntries
              .where((entry) => entry.tags.contains(_selectedTag))
              .toList();
    final recentEntries = filteredEntries
      ..sort((a, b) => b.date.compareTo(a.date));
    final todayEntry = filteredEntries.cast<JournalEntry?>().firstWhere((
      entry,
    ) {
      if (entry == null) return false;
      final now = DateTime.now();
      return entry.date.year == now.year &&
          entry.date.month == now.month &&
          entry.date.day == now.day;
    }, orElse: () => null);
    final moodStats = <String, int>{};
    for (final entry in allEntries) {
      moodStats[entry.moodEmoji] = (moodStats[entry.moodEmoji] ?? 0) + 1;
    }

    return Scaffold(
      appBar: GlobalAppBar(
        title: 'Journal',
        showFilterMenu: true,
        filterItems: [
          const FilterMenuItem(value: 'all', label: 'All Entries'),
          ...AppConstants.journalTags.map(
            (tag) => FilterMenuItem(value: tag, label: tag),
          ),
        ],
        selectedFilter: _selectedTag ?? 'all',
        onFilterChanged: (value) {
          setState(() {
            _selectedTag = value == 'all' ? null : value;
            _visibleEntryCount = _pageSize;
          });
        },
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.read(journalProvider.notifier).fetchJournalEntries();
          setState(() {
            _visibleEntryCount = _pageSize;
          });
        },
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount:
              3 +
              recentEntries.take(_visibleEntryCount).length +
              (recentEntries.length > _visibleEntryCount ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == 0) return _buildTodayPrompt(todayEntry);
            if (index == 1) return const SizedBox(height: 16);
            if (index == 2) return _buildMoodStats(moodStats);
            final visibleEntries = recentEntries
                .take(_visibleEntryCount)
                .toList();
            final entryIndex = index - 3;
            if (entryIndex == visibleEntries.length) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final entry = visibleEntries[entryIndex];
            return _buildJournalEntryCard(entry);
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddJournalDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildTodayPrompt(JournalEntry? todayEntry) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.today, color: Colors.blue),
                const SizedBox(width: 8),
                const Text(
                  'Today\'s Reflection',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (todayEntry != null)
                  Icon(Icons.check_circle, color: Colors.green, size: 20),
              ],
            ),
            const SizedBox(height: 12),
            if (todayEntry == null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'How are you feeling today?',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: AppConstants.moodEmojis
                        .map(
                          (emoji) => GestureDetector(
                            onTap: () => _showAddJournalDialog(
                              context,
                              moodEmoji: emoji,
                            ),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 32),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              )
            else
              _buildTodayEntry(todayEntry),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayEntry(JournalEntry entry) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(entry.moodEmoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                entry.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        if (entry.imageUrl != null) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              entry.imageUrl!,
              height: 100,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ],
        if (entry.content.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            entry.content,
            style: const TextStyle(color: Colors.grey),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (entry.tags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            children: entry.tags
                .map(
                  (tag) => Chip(
                    label: Text(tag),
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.primary.withOpacity(0.1),
                    labelStyle: const TextStyle(fontSize: 12),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildMoodStats(Map<String, int> moodStats) {
    if (moodStats.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mood Overview',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: moodStats.entries
                  .map(
                    (entry) => Column(
                      children: [
                        Text(entry.key, style: const TextStyle(fontSize: 24)),
                        Text(
                          '${entry.value}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentEntries(List<JournalEntry> entries) {
    if (entries.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Column(
              children: [
                Icon(Icons.book_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No journal entries yet',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Start writing to track your thoughts and mood',
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Entries',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: Duration(milliseconds: 300 + index * 60),
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: child,
                  ),
                ),
                child: _buildJournalEntryCard(entry),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildJournalEntryCard(JournalEntry entry) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(
            context,
          ).colorScheme.primary.withOpacity(0.1),
          child: Text(entry.moodEmoji, style: const TextStyle(fontSize: 20)),
        ),
        title: Text(
          entry.title,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (entry.content.isNotEmpty) ...[
              Text(entry.content, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
            ],
            Text(
              DateFormat('MMM dd, yyyy').format(entry.date),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (entry.tags.isNotEmpty) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 4,
                children: entry.tags
                    .take(3)
                    .map(
                      (tag) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 10,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
        trailing: GlobalPopupMenu(
          onSelected: (value) {
            if (value == 'edit') {
              _showEditJournalDialog(context, entry);
            } else if (value == 'delete') {
              _showDeleteConfirmation(context, entry);
            }
          },
          items: const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
          icon: Icons.more_vert,
          tooltip: 'More',
        ),
        onTap: () => _showJournalDetailDialog(context, entry),
      ),
    );
  }

  void _showAddJournalDialog(BuildContext context, {String? moodEmoji}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AddJournalDialog(moodEmoji: moodEmoji),
    );
  }

  void _showEditJournalDialog(BuildContext context, JournalEntry entry) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AddJournalDialog(entry: entry),
    );
  }

  void _showJournalDetailDialog(BuildContext context, JournalEntry entry) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Text(entry.moodEmoji),
            const SizedBox(width: 8),
            Expanded(child: Text(entry.title)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (entry.imageUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(entry.imageUrl!),
                ),
                const SizedBox(height: 16),
              ],
              if (entry.content.isNotEmpty) ...[
                Text(entry.content),
                const SizedBox(height: 16),
              ],
              Text(
                'Date: ${DateFormat('EEEE, MMMM dd, yyyy').format(entry.date)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              if (entry.tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  children: entry.tags
                      .map(
                        (tag) => Chip(
                          label: Text(tag),
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary.withOpacity(0.1),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, JournalEntry entry) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Delete Entry'),
        content: Text('Are you sure you want to delete "${entry.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(journalProvider.notifier).deleteJournalEntry(entry.id);
              Navigator.of(context).pop();
              _showSnackBar(context, 'Journal entry deleted successfully');
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class AddJournalDialog extends ConsumerStatefulWidget {
  final JournalEntry? entry;
  final String? moodEmoji;

  const AddJournalDialog({super.key, this.entry, this.moodEmoji});

  @override
  ConsumerState<AddJournalDialog> createState() => _AddJournalDialogState();
}

class _AddJournalDialogState extends ConsumerState<AddJournalDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _selectedMood = '😄';
  List<String> _selectedTags = [];
  File? _image;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.entry != null) {
      _titleController.text = widget.entry!.title;
      _contentController.text = widget.entry!.content;
      _selectedMood = widget.entry!.moodEmoji;
      _selectedTags = List.from(widget.entry!.tags);
    } else if (widget.moodEmoji != null) {
      _selectedMood = widget.moodEmoji!;
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomDialog(
      title: widget.entry == null ? 'Add Journal Entry' : 'Edit Entry',
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(
                  labelText: 'Content (optional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 4,
              ),
              const SizedBox(height: 16),
              if (_image != null) Image.file(_image!, height: 150),
              if (widget.entry?.imageUrl != null && _image == null)
                Image.network(widget.entry!.imageUrl!, height: 150),
              TextButton.icon(
                icon: const Icon(Icons.add_a_photo),
                label: Text(
                  _image != null || widget.entry?.imageUrl != null
                      ? 'Change Photo'
                      : 'Add Photo',
                ),
                onPressed: _pickImage,
              ),
              const SizedBox(height: 16),
              const Text('How are you feeling?'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: AppConstants.moodEmojis
                    .map(
                      (emoji) => GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedMood = emoji;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _selectedMood == emoji
                                ? Theme.of(
                                    context,
                                  ).colorScheme.primary.withOpacity(0.2)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              const Text('Tags (optional)'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                children: AppConstants.journalTags
                    .map(
                      (tag) => CustomFilterChip(
                        label: tag,
                        selected: _selectedTags.contains(tag),
                        onSelected: () {
                          setState(() {
                            if (_selectedTags.contains(tag)) {
                              _selectedTags.remove(tag);
                            } else {
                              _selectedTags.add(tag);
                            }
                          });
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveJournalEntry,
          child: Text(widget.entry == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }

  void _saveJournalEntry() async {
    if (_formKey.currentState!.validate()) {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      String? imageUrl;
      if (_image != null) {
        final fileName =
            '${user.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        await Supabase.instance.client.storage
            .from('journals')
            .upload(fileName, _image!);
        imageUrl = Supabase.instance.client.storage
            .from('journals')
            .getPublicUrl(fileName);
      }

      final now = DateTime.now();
      final entry = JournalEntry(
        id:
            widget.entry?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text,
        content: _contentController.text,
        moodEmoji: _selectedMood,
        date: widget.entry?.date ?? DateTime.now(),
        tags: _selectedTags,
        createdAt: widget.entry?.createdAt ?? now,
        updatedAt: now,
        userId: user.id,
        imageUrl: imageUrl ?? widget.entry?.imageUrl,
      );

      if (widget.entry == null) {
        ref.read(journalProvider.notifier).addJournalEntry(entry);
        Navigator.of(context).pop();
        _showSnackBar(context, 'Journal entry added successfully');
      } else {
        ref.read(journalProvider.notifier).updateJournalEntry(entry);
        Navigator.of(context).pop();
        _showSnackBar(context, 'Journal entry updated successfully');
      }
    }
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
