// SignUpView.dart
// Author: Elijah Gutierrez
// Date: 2026-11-18

import 'package:flutter/material.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/viewmodels/AuthFormValidators.dart';
import 'package:tether_social/viewmodels/SignUpViewModel.dart';

class SignUpView extends StatefulWidget {
  final AuthService auth;
  const SignUpView({super.key, required this.auth});

  @override
  State<SignUpView> createState() => _SignUpViewState();

}

class _SignUpViewState extends State<SignUpView> {
  late final SignUpViewModel _viewModel = SignUpViewModel(widget.auth);

  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _viewModel.dispose();
    _displayNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await _viewModel.signUp(
      displayName: _displayNameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (ok && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst); // back to login
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, child) {
        final busy = _viewModel.isBusy;
        return Scaffold(
          appBar: AppBar(title: const Text('Sign Up')),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _displayNameController,
                    decoration: const InputDecoration(labelText: 'Display Name'),
                    validator: AuthFormValidators.displayName,
                  ),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: AuthFormValidators.email,
                  ),
                  TextFormField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                        onPressed: () {
                          setState(() {
                            _hidePassword = !_hidePassword;
                          });
                        },
                      ),
                    ),
                    obscureText: _hidePassword,
                    validator: AuthFormValidators.password,
                  ),
                  Row(
                    children: [
                      Checkbox(
                        value: _viewModel.agreedToHumanMadePledge,
                        onChanged: (value) {
                          if (value != null) {
                            _viewModel.setPledge(value);
                          }
                        },
                      ),
                      const Expanded(child: Text('I agree that what I share is my own, human-made work.')),
                    ],
                  ),
                  if (_viewModel.error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(_viewModel.error!, style: TextStyle(color: theme.colorScheme.error)),
                    ),
                  ElevatedButton(
                    onPressed: busy ? null : _submit,
                    child: busy ? const CircularProgressIndicator() : const Text('Sign Up'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}



