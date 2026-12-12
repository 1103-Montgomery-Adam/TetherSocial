// LoginView.dart
// Author: Elijah Gutierrez
// Date: 2026-11-18

import 'package:flutter/material.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/viewmodels/AuthFormValidators.dart';
import 'package:tether_social/viewmodels/LoginViewModel.dart';
import 'package:tether_social/views/SignUpView.dart';
import 'package:tether_social/viewmodels/SignUpViewModel.dart';

class LoginView extends StatefulWidget {
  final AuthService auth;
  const LoginView({super.key, required this.auth});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  // (2) The ViewModel lives as long as this screen does.
  late final LoginViewModel _viewModel = LoginViewModel(widget.auth);

  // Form state belongs to the view: text controllers and the form key.
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true; // purely visual, so it stays in the view

  @override
  void dispose() {
    _viewModel.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    // validate() runs every field's validator and shows its error text.
    if (_formKey.currentState!.validate()) {
      _viewModel.signIn(_emailController.text, _passwordController.text);
    }
    // No navigation here: once signIn succeeds, AuthService notifies main.dart,
    // which swaps this screen for VerifyEmailView or HomeView.
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // (3) Rebuild whenever the ViewModel changes (busy, error, info).
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, child) {
        final busy = _viewModel.isBusy;

        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Icon(Icons.graphic_eq, size: 48, color: theme.colorScheme.primary),
                      const SizedBox(height: 12),
                      Text('Welcome to Tether',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 8),
                      Text('Share and make music with real artists.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 28),

                      // Form fields
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _emailController,
                              enabled: !busy,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                border: OutlineInputBorder(),
                              ),
                              validator: AuthFormValidators.email,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              enabled: !busy,
                              obscureText: _hidePassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: Icon(_hidePassword
                                      ? Icons.visibility
                                      : Icons.visibility_off),
                                  onPressed: () =>
                                      setState(() => _hidePassword = !_hidePassword),
                                ),
                              ),
                              validator: (value) => (value == null || value.isEmpty)
                                  ? 'Enter your password.'
                                  : null,
                              onFieldSubmitted: (_) => _submit(), // Enter key logs in
                            ),
                          ],
                        ),
                      ),

                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: busy
                              ? null
                              : () => _viewModel.forgotPassword(_emailController.text),
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Main action. onPressed: null greys the button out.
                      FilledButton(
                        onPressed: busy ? null : _submit,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('Log in'),
                        ),
                      ),

                      // Status from the ViewModel
                      if (busy)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: LinearProgressIndicator(),
                        ),
                      if (_viewModel.error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(_viewModel.error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: theme.colorScheme.error)),
                        ),
                      if (_viewModel.info != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(_viewModel.info!, textAlign: TextAlign.center),
                        ),

                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('New here?'),
                          TextButton(
                            onPressed: busy ? null : _openSignUp,
                            child: const Text('Create an account'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openSignUp() {
     Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SignUpView(auth:(widget.auth)),
     )
  );    
}
}