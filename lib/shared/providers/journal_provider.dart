import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/core/utils/hive_service.dart';
import 'package:lifehub/shared/models/journal_entry.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final journalProvider =
    StateNotifierProvider<JournalNotifier, List<JournalEntry>>((ref) {
      return JournalNotifier();
    });

class JournalNotifier extends StateNotifier<List<JournalEntry>> {
  JournalNotifier() : super([]) {
    fetchJournalEntries();
  }

  Future<void> fetchJournalEntries() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final response = await Supabase.instance.client
        .from('journal_entries')
        .select()
        .eq('user_id', user.id)
        .order('date', ascending: false);
    if (response is List) {
      state = response.map((json) => JournalEntry.fromJson(json)).toList();
    }
  }

  Future<void> addJournalEntry(JournalEntry entry) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final newEntry = entry.copyWith(userId: user.id);
    await Supabase.instance.client
        .from('journal_entries')
        .insert(newEntry.toJson());
    await fetchJournalEntries();
  }

  Future<void> updateJournalEntry(JournalEntry entry) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('journal_entries')
        .update(entry.toJson())
        .eq('id', entry.id)
        .eq('user_id', user.id);
    await fetchJournalEntries();
  }

  Future<void> deleteJournalEntry(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('journal_entries')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id);
    await fetchJournalEntries();
  }

  List<JournalEntry> getEntriesByDate(DateTime date) {
    return state.where((entry) {
      return entry.date.year == date.year &&
          entry.date.month == date.month &&
          entry.date.day == date.day;
    }).toList();
  }

  List<JournalEntry> getEntriesByTag(String tag) {
    return state.where((entry) => entry.tags.contains(tag)).toList();
  }

  JournalEntry? getTodayEntry() {
    final today = DateTime.now();
    final todayEntries = getEntriesByDate(today);
    return todayEntries.isNotEmpty ? todayEntries.first : null;
  }

  List<JournalEntry> getRecentEntries(int count) {
    final sortedEntries = List<JournalEntry>.from(state)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sortedEntries.take(count).toList();
  }

  // TODO: Optionally sync with Hive for offline support
}
