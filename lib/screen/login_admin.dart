import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LoginAdminPage extends StatefulWidget {
  const LoginAdminPage({super.key});
  @override
  State<LoginAdminPage> createState() => _LoginAdminPageState();
}

class _LoginAdminPageState extends State<LoginAdminPage> with SingleTickerProviderStateMixin {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _auth = FirebaseAuth.instance;
  late final AnimationController _controller;
  late final Animation<double> _fade;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))..forward();
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _checkCurrentUser();
  }

  Future<bool> _hasAdminClaim(User user, {bool refresh = false}) async {
    final token = await user.getIdTokenResult(refresh);
    return token.claims?['admin'] == true;
  }

  Future<void> _checkCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      if (await _hasAdminClaim(user, refresh: true) && mounted) {
        Navigator.pushReplacementNamed(context, '/dashboard');
      } else {
        await _auth.signOut();
      }
    } catch (_) {
      await _auth.signOut();
    }
  }

  Future<void> _login() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: _email.text.trim().toLowerCase(),
        password: _password.text,
      );
      final user = credential.user;
      if (user == null || !await _hasAdminClaim(user, refresh: true)) {
        await _auth.signOut();
        throw Exception('This account does not have the required MYA SWITCH administrator permission.');
      }
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/dashboard');
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = e.message ?? e.code);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: FadeTransition(opacity: _fade, child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(child: Padding(padding: const EdgeInsets.all(28), child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.admin_panel_settings, size: 56, color: Color(0xFFF6A623)),
            const SizedBox(height: 12),
            Text('MYA SWITCH ADMIN', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('Secure administrator access'),
            const SizedBox(height: 28),
            TextField(controller: _email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(labelText: 'Administrator email', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextField(controller: _password, obscureText: _obscure, onSubmitted: (_) => _login(), decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), border: const OutlineInputBorder(), suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _obscure = !_obscure)))),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
            ],
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _login, child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Sign in'))),
          ],
        ))),
      )),
    )),
  );

  @override
  void dispose() { _controller.dispose(); _email.dispose(); _password.dispose(); super.dispose(); }
}
