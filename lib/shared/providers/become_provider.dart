import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:lifehub/features/become/become_identity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final becomeIdentityProvider =
    StateNotifierProvider<BecomeIdentityNotifier, List<BecomeIdentity>>((ref) {
      return BecomeIdentityNotifier();
    });

class BecomeIdentityNotifier extends StateNotifier<List<BecomeIdentity>> {
  static const String _boxName = 'become_identities';
  Box<BecomeIdentity>? _box;

  BecomeIdentityNotifier() : super([]) {
    fetchIdentities();
  }

  Future<void> fetchIdentities() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final response = await Supabase.instance.client
        .from('become_identities')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    if (response is List) {
      state = response.map((json) => BecomeIdentity.fromJson(json)).toList();
    }
    // Optionally sync to Hive
    _box ??= await Hive.openBox<BecomeIdentity>(_boxName);
    await _box!.clear();
    for (final identity in state) {
      await _box!.put(identity.id, identity);
    }
  }

  Future<void> addIdentity(BecomeIdentity identity) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final newIdentity = BecomeIdentity(
      id: identity.id,
      title: identity.title,
      category: identity.category,
      emoji: identity.emoji,
      createdAt: identity.createdAt,
    );
    await Supabase.instance.client
        .from('become_identities')
        .insert(newIdentity.toJson(userId: user.id));
    await fetchIdentities();
  }

  Future<void> updateIdentity(BecomeIdentity identity) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('become_identities')
        .update(identity.toJson(userId: user.id))
        .eq('id', identity.id)
        .eq('user_id', user.id);
    await fetchIdentities();
  }

  Future<void> deleteIdentity(String id) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Supabase.instance.client
        .from('become_identities')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id);
    await fetchIdentities();
  }
}

final becomeReflectionProvider =
    StateNotifierProvider<BecomeReflectionNotifier, List<BecomeReflection>>((
      ref,
    ) {
      return BecomeReflectionNotifier();
    });

class BecomeReflectionNotifier extends StateNotifier<List<BecomeReflection>> {
  static const String _boxName = 'become_reflections';
  Box<BecomeReflection>? _box;

  BecomeReflectionNotifier() : super([]) {
    fetchReflections();
  }

  Future<void> fetchReflections() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final response = await Supabase.instance.client
        .from('become_reflections')
        .select()
        .eq('user_id', user.id)
        .order('date', ascending: false);
    if (response is List) {
      state = response.map((json) => BecomeReflection.fromJson(json)).toList();
    }
    // Optionally sync to Hive
    _box ??= await Hive.openBox<BecomeReflection>(_boxName);
    await _box!.clear();
    for (final reflection in state) {
      await _box!.put(reflection.id, reflection);
    }
  }

  Future<void> addOrUpdateReflection(BecomeReflection reflection) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final newReflection = BecomeReflection(
      id: reflection.id,
      identityId: reflection.identityId,
      date: reflection.date,
      score: reflection.score,
      note: reflection.note,
    );
    // Optimistically update local state
    state = [
      ...state.where(
        (r) =>
            !(r.identityId == reflection.identityId &&
                r.date == reflection.date),
      ),
      newReflection,
    ];
    // Upsert (insert or update)
    await Supabase.instance.client
        .from('become_reflections')
        .upsert(newReflection.toJson(userId: user.id));
    await fetchReflections();
  }

  List<BecomeReflection> reflectionsForIdentity(String identityId) {
    return state.where((r) => r.identityId == identityId).toList();
  }

  BecomeReflection? reflectionForIdentityOnDate(
    String identityId,
    DateTime date,
  ) {
    final key = '${identityId}_${date.toIso8601String().substring(0, 10)}';
    return _box?.get(key);
  }
}
