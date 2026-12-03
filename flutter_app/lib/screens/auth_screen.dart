import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_state.dart';
import '../cloud.dart';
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
  bool _show = false;
  bool _needsConfirm = false;
  String _error = '';
  String _info = '';

  bool get _valid => _email.text.contains('@') && _pass.text.length >= 6;

  String _friendly(Object e) {
    final m = (e is AuthException ? e.message : e.toString()).toLowerCase();
    if (m.contains('not confirmed')) {
      _needsConfirm = true;
      return 'Your email is not confirmed yet. Open the confirmation email we sent you, then sign in.';
    }
    if (m.contains('invalid login')) {
      return 'Wrong email or password. If you have no account yet, tap "Create account".';
    }
    if (m.contains('rate limit') || m.contains('too many')) {
      return 'Too many attempts. Wait a minute and try again.';
    }
    if (m.contains('password') && m.contains('characters')) {
      return 'Password is too short. Use at least 6 characters.';
    }
    if (m.contains('already') && m.contains('registered')) {
      return 'This email already has an account. Tap "Sign in".';
    }
    if (m.contains('failed host lookup') || m.contains('xmlhttprequest') || m.contains('network') || m.contains('failed to fetch')) {
      return 'Cannot reach the server. Check your internet and try again.';
    }
    return e is AuthException ? e.message : e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = '';
      _info = '';
      _needsConfirm = false;
    });
    try {
      if (_signUp) {
        final inNow = await widget.state.signUp(_email.text, _pass.text);
        if (!inNow) {
          _needsConfirm = true;
          _signUp = false;
          _info = 'Account created. We sent a confirmation email to ${_email.text.trim()}. Open it, tap the link, then come back and sign in.';
        }
      } else {
        await widget.state.signIn(_email.text, _pass.text);
      }
    } catch (e) {
      _error = _friendly(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _resend() async {
    setState(() => _busy = true);
    try {
      await Cloud.resendConfirmation(_email.text);
      _info = 'Confirmation email sent again. Check your inbox and spam.';
      _error = '';
    } catch (e) {
      _error = _friendly(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _reset() async {
    if (!_email.text.contains('@')) {
      setState(() => _error = 'Type your email first, then tap "Forgot password".');
      return;
    }
    setState(() => _busy = true);
    try {
      await Cloud.resetPassword(_email.text);
      _info = 'Password reset email sent to ${_email.text.trim()}.';
      _error = '';
    } catch (e) {
      _error = _friendly(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _banner(String text, Color color, IconData icon) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(.5)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.35))),
        ]),
      );

  Widget _tab(String label, bool active, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: active ? kAccent : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
            ),
            alignment: Alignment.center,
            child: Text(label,
                style: TextStyle(fontWeight: FontWeight.w700, color: active ? kBg : kMuted)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1B1A45), kBg],
          ),
        ),
        child: SafeArea(
          child: CenteredPage(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
              children: [
                const Center(child: LogoBadge(size: 68)),
                const SizedBox(height: 18),
                const Center(
                  child: Text('IdeaForge',
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Text('Capture ideas. Get coached. Ship them.',
                      style: TextStyle(color: kMuted)),
                ),
                const SizedBox(height: 28),
                Panel(
                  radius: 24,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: kBg,
                          borderRadius: BorderRadius.circular(26),
                        ),
                        child: Row(children: [
                          _tab('Sign in', !_signUp, () => setState(() {
                                _signUp = false;
                                _error = '';
                                _info = '';
                              })),
                          _tab('Create account', _signUp, () => setState(() {
                                _signUp = true;
                                _error = '';
                                _info = '';
                              })),
                        ]),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                            labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pass,
                        obscureText: !_show,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _valid && !_busy ? _submit() : null,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: _signUp ? 'At least 6 characters' : null,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_show ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _show = !_show),
                          ),
                        ),
                      ),
                      if (_error.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _banner(_error, const Color(0xFFFF7A7A), Icons.error_outline),
                      ],
                      if (_info.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _banner(_info, const Color(0xFF5BE3A8), Icons.mark_email_read_outlined),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _valid && !_busy ? _submit : null,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(_signUp ? 'Create account' : 'Sign in'),
                      ),
                      if (_needsConfirm)
                        TextButton(
                          onPressed: _busy || !_email.text.contains('@') ? null : _resend,
                          child: const Text('Resend confirmation email'),
                        ),
                      if (!_signUp)
                        TextButton(
                          onPressed: _busy ? null : _reset,
                          child: const Text('Forgot password?'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: widget.state.continueAsGuest,
                  child: const Text('Continue without an account'),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Text('Without an account, ideas stay on this device only.',
                      style: TextStyle(color: kMuted, fontSize: 12)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
