import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/core/utils/hive_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final currencyProvider = StateNotifierProvider<CurrencyNotifier, String>((ref) {
  return CurrencyNotifier();
});

class CurrencyNotifier extends StateNotifier<String> {
  CurrencyNotifier() : super('INR') {
    _loadCurrency();
  }

  Future<void> _loadCurrency() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      final res = await Supabase.instance.client
          .from('user_settings')
          .select('currency')
          .eq('user_id', user.id)
          .maybeSingle();
      if (res != null && res['currency'] != null) {
        state = res['currency'] as String;
        return;
      }
    }
    final saved = HiveService.settingsBox.get('currency', defaultValue: 'NPR');
    state = saved;
  }

  Future<void> setCurrency(String currency) async {
    state = currency;
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      final existing = await Supabase.instance.client
          .from('user_settings')
          .select('id')
          .eq('user_id', user.id)
          .maybeSingle();
      if (existing != null) {
        await Supabase.instance.client
            .from('user_settings')
            .update({'currency': currency})
            .eq('user_id', user.id);
      } else {
        await Supabase.instance.client.from('user_settings').insert({
          'user_id': user.id,
          'currency': currency,
        });
      }
    }
    HiveService.settingsBox.put('currency', currency);
  }
}
