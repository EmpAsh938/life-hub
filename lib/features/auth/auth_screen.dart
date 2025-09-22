import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

final authModeProvider = StateProvider<AuthMode>((ref) => AuthMode.login);

enum AuthMode { login, signup, reset }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  String? _message;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _insertDefaultUserSettings(String userId) async {
    // Insert default budget categories
    await Supabase.instance.client.from('budget_categories').insert({
      'user_id': userId,
      'categories': {
        'needs': [
          'Rent',
          'Groceries',
          'Utilities',
          'Healthcare',
          'Insurance',
          'Transport',
          'Bills',
          'Education',
          'Phone',
          'Internet',
          'Childcare',
          'Loan',
          'Medical',
          'Fuel',
          'EMI',
          'Tax',
          'Other Needs',
        ],
        'wants': [
          'Dining',
          'Entertainment',
          'Shopping',
          'Travel',
          'Subscriptions',
          'Gifts',
          'Personal Care',
          'Hobbies',
          'Other Wants',
        ],
        'savings': [
          'Savings',
          'Investments',
          'Emergency Fund',
          'Retirement',
          'Other Savings',
        ],
      },
    });
    // Insert default currency
    await Supabase.instance.client.from('user_settings').insert({
      'user_id': userId,
      'currency': 'INR',
    });
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _message = null;
    });
    final mode = ref.read(authModeProvider);
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();
    final supabase = Supabase.instance.client.auth;
    try {
      if (mode == AuthMode.login) {
        final res = await supabase.signInWithPassword(
          email: email,
          password: password,
        );
        if (res.user == null) throw Exception('Invalid credentials');
        _message = 'Welcome back!';
      } else if (mode == AuthMode.signup) {
        if (password != confirmPassword) {
          throw Exception('Passwords do not match');
        }
        final res = await supabase.signUp(email: email, password: password);
        if (res.user == null) throw Exception('Sign up failed');
        // Insert default settings for new user
        // await _insertDefaultUserSettings(res.user!.id);
        // Navigate to onboarding
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/onboarding');
        }
        //_message = 'Check your email to confirm your account!';
      } else if (mode == AuthMode.reset) {
        await supabase.resetPasswordForEmail(email);
        _message = 'Password reset email sent!';
      }
    } on AuthException catch (e) {
      _message = e.message;
    } catch (e) {
      _message = e.toString();
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(authModeProvider);
    final isLogin = mode == AuthMode.login;
    final isSignup = mode == AuthMode.signup;
    final isReset = mode == AuthMode.reset;
    final theme = Theme.of(context);
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF6D5DF6), Color(0xFF4FD6C7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Container(
                width: 400,
                constraints: const BoxConstraints(maxWidth: 400),
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: theme.cardColor.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isLogin
                            ? 'Welcome Back!'
                            : isSignup
                            ? 'Create Account'
                            : 'Reset Password',
                        style: GoogleFonts.poppins(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty || !v.contains('@')
                            ? 'Enter a valid email'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      if (!isReset) ...[
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          validator: (v) => v == null || v.length < 6
                              ? 'Password must be at least 6 characters'
                              : null,
                        ),
                        if (isSignup) ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscurePassword,
                            decoration: const InputDecoration(
                              labelText: 'Confirm Password',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            validator: (v) => v != _passwordController.text
                                ? 'Passwords do not match'
                                : null,
                          ),
                        ],
                      ],
                      if (_message != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          _message!,
                          style: TextStyle(
                            color:
                                _message!.toLowerCase().contains('success') ||
                                    _message!.toLowerCase().contains('welcome')
                                ? Colors.green
                                : Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 24),
                      _loading
                          ? const Center(child: CircularProgressIndicator())
                          : ElevatedButton(
                              onPressed: () {
                                if (_formKey.currentState!.validate()) {
                                  _submit();
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              child: Text(
                                isLogin
                                    ? 'Sign In'
                                    : isSignup
                                    ? 'Sign Up'
                                    : 'Send Reset Email',
                              ),
                            ),
                      const SizedBox(height: 16),
                      if (isLogin)
                        TextButton(
                          onPressed: () =>
                              ref.read(authModeProvider.notifier).state =
                                  AuthMode.reset,
                          child: const Text('Forgot password?'),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isLogin
                                ? "Don't have an account? "
                                : isSignup
                                ? 'Already have an account? '
                                : 'Remembered your password? ',
                            style: const TextStyle(fontSize: 14),
                          ),
                          GestureDetector(
                            onTap: () {
                              ref.read(authModeProvider.notifier).state =
                                  isLogin ? AuthMode.signup : AuthMode.login;
                            },
                            child: Text(
                              isLogin
                                  ? 'Sign Up'
                                  : isSignup
                                  ? 'Sign In'
                                  : 'Sign In',
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
