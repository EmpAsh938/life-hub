import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../shared/providers/currency_provider.dart';
import '../../shared/providers/budget_category_provider.dart';
import '../../core/constants/app_constants.dart';
import '../../shared/widgets/app_logo.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late TextEditingController _categoryController;
  String _selectedGroup = 'Needs';
  String? _currency;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _categoryController = TextEditingController();
    _currency = ref.read(currencyProvider);
  }

  @override
  void dispose() {
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding(BuildContext context) async {
    setState(() => _saving = true);
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      await Supabase.instance.client
          .from('user_settings')
          .update({'onboarding_complete': true})
          .eq('user_id', user.id);
    }
    setState(() => _saving = false);
    Navigator.of(context).pushReplacementNamed('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = ref.watch(currencyProvider);
    final categories = ref.watch(budgetCategoryProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Welcome to LifeHub!'),
        automaticallyImplyLeading: false,
      ),
      body: _saving
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppLogo(type: AppLogoType.full, height: 100),
                  const SizedBox(height: 24),
                  Text(
                    'Let’s get you set up!',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Choose your preferred currency:',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<String>(
                    value: currency,
                    items: [
                      for (final code in AppConstants.currencyList)
                        DropdownMenuItem(
                          value: code,
                          child: Text(
                            '$code (${AppConstants.getCurrencySymbol(code)})',
                          ),
                        ),
                    ],
                    onChanged: (val) async {
                      if (val != null) {
                        await ref
                            .read(currencyProvider.notifier)
                            .setCurrency(val);
                        setState(() => _currency = val);
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Review your budget categories:',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final group in ['Needs', 'Wants', 'Savings'])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(group),
                            selected: _selectedGroup == group,
                            onSelected: (_) =>
                                setState(() => _selectedGroup = group),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final cat
                          in _selectedGroup == 'Needs'
                              ? categories.needs
                              : _selectedGroup == 'Wants'
                              ? categories.wants
                              : categories.savings)
                        Chip(
                          label: Text(cat),
                          onDeleted: () {
                            ref
                                .read(budgetCategoryProvider.notifier)
                                .removeCategory(_selectedGroup, cat);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _categoryController,
                          decoration: InputDecoration(
                            labelText: 'Add category to $_selectedGroup',
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          final text = _categoryController.text.trim();
                          if (text.isNotEmpty) {
                            ref
                                .read(budgetCategoryProvider.notifier)
                                .addCategory(_selectedGroup, text);
                            _categoryController.clear();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _saving
                        ? null
                        : () => _finishOnboarding(context),
                    child: const Text('Get Started'),
                  ),
                ],
              ),
            ),
    );
  }
}
