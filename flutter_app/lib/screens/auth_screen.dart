import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme.dart';

class AuthScreen extends StatefulWidget {
  final AppState state;
  const AuthScreen({super.key, required this.state});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  String _message = '';

  bool get _valid => _email.text.contains('@') && _pass.text.length >= 6;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _message = '';
    });
    try {
      if (_signUp) {
        await widget.state.signUp(_email.text, _pass.text);
        _message = 'Account created. If email confirmation is enabled, verify your email, then sign in.';
        _signUp = false;
      } else {
        await widget.state.signIn(_email.text, _pass.text);
      }
    } catch (e) {
      _message = e.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CenteredPage(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 40),
              const Align(alignment: Alignment.centerLeft, child: LogoBadge(size: 52)),
              const SizedBox(height: 18),
              Text(_signUp ? 'Create your account' : 'Welcome back',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Sign in to access your ideas across sessions.', style: TextStyle(color: kMuted)),
              const SizedBox(height: 24),
              Panel(
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _pass,
                      obscureText: true,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _valid && !_busy ? _submit() : null,
                      decoration: const InputDecoration(labelText: 'Password'),
                    ),
                    if (_message.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(_message, style: const TextStyle(color: kMuted)),
                    ],
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _valid && !_busy ? _submit : null,
                      child: Text(_busy ? 'Please wait…' : _signUp ? 'Create account' : 'Sign in'),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _signUp = !_signUp;
                        _message = '';
                      }),
                      child: Text(_signUp ? 'Already have an account? Sign in' : 'New to IdeaForge? Create account'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: widget.state.continueAsGuest,
                child: const Text('Continue without an account (this device only)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
