import 'package:flutter/material.dart';

import 'api.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

/// True when the user may continue: already logged in, running offline demo, or just logged in.
Future<bool> ensureLoggedIn(BuildContext context) async {
  final s = AppState.instance;
  if (!s.online || s.account != null) return true;
  final ok = await Navigator.of(context).push<bool>(
    fadeRoute<bool>(const AuthScreen(reason: 'Log in or create an account to complete your booking.')),
  );
  return ok == true;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.reason});
  final String? reason;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _register = false, _busy = false, _hide = true;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final s = AppState.instance;
    try {
      if (_register) {
        await s.register(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
          phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        );
      } else {
        await s.login(_email.text.trim(), _password.text);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          PageHeader(_register ? 'Create account' : 'Welcome back', back: true),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                      widget.reason ??
                          (_register ? 'Sign up to book rooms and save favorites.' : 'Log in to see your bookings and favorites.'),
                      style: tBody),
                  const SizedBox(height: 22),
                  if (_register) ...[
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: fieldDecoration('Full name', icon: Icons.person_outline),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Please enter your name' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: fieldDecoration('Email address', icon: Icons.mail_outline),
                    validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '') ? null : 'Enter a valid email',
                  ),
                  const SizedBox(height: 12),
                  if (_register) ...[
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: fieldDecoration('Phone (optional)', icon: Icons.phone_outlined),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _password,
                    obscureText: _hide,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: fieldDecoration('Password', icon: Icons.lock_outline).copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: C.muted, size: 20),
                        onPressed: () => setState(() => _hide = !_hide),
                      ),
                    ),
                    validator: (v) =>
                        (v ?? '').length < (_register ? 8 : 1) ? (_register ? 'Use at least 8 characters' : 'Enter your password') : null,
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(_register ? 'Create account' : 'Log in', loading: _busy, onPressed: _submit),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: _busy ? null : () => setState(() => _register = !_register),
                      child: Text(
                        _register ? 'Already have an account? Log in' : 'New here? Create an account',
                        style: const TextStyle(color: C.goldText, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
