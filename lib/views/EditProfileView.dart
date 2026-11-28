// EditProfileView.dart
// Author: Elijah 
// Date: 2026-11-28
//
// Opened from the Profile tab. Shares the Profile tab's viewmodel, so saved
// changes show up there as soon as this page closes. It does NOT dispose the
// viewmodel, because the Profile tab owns it.
import 'package:flutter/material.dart';
import 'package:tether_social/viewmodels/UserAccountViewModel.dart';

class EditProfileView extends StatefulWidget {
  final UserAccountViewModel viewModel;
  const EditProfileView({super.key, required this.viewModel});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _bioController;
  late final TextEditingController _instrumentsController;
  late final Set<String> _genres;

  UserAccountViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    final p = _viewModel.profile!;
    // Start the form with what's saved now.
    _nameController = TextEditingController(text: _viewModel.displayName);
    _bioController = TextEditingController(text: p.bio);
    _instrumentsController = TextEditingController(text: p.instruments.join(', '));
    _genres = {...p.genres};
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _instrumentsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await _viewModel.saveProfile(
      displayName: _nameController.text,
      bio: _bioController.text,
      instrumentsText: _instrumentsController.text,
      genres: _genres.toList(),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, child) {
        final saving = _viewModel.isSaving;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Edit profile'),
            actions: [
              TextButton(
                onPressed: saving ? null : _save,
                child: const Text('Save'),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (saving) const LinearProgressIndicator(),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nameController,
                          enabled: !saving,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Artist name',
                            border: OutlineInputBorder(),
                          ),
                          validator: UserAccountViewModel.validateDisplayName,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _bioController,
                          enabled: !saving,
                          maxLines: 4,
                          maxLength: 300,
                          decoration: const InputDecoration(
                            labelText: 'Bio',
                            hintText: 'Who you are and what you make',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: UserAccountViewModel.validateBio,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _instrumentsController,
                          enabled: !saving,
                          decoration: const InputDecoration(
                            labelText: 'Instruments / roles',
                            hintText: 'Guitar, vocals, production',
                            helperText: 'Separate with commas',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text('Genres', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final g in UserAccountViewModel.genreOptions)
                              FilterChip(
                                label: Text(g),
                                selected: _genres.contains(g),
                                onSelected: saving
                                    ? null
                                    : (on) => setState(() => on ? _genres.add(g) : _genres.remove(g)),
                              ),
                          ],
                        ),
                        if (_viewModel.error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(_viewModel.error!,
                                style: TextStyle(color: theme.colorScheme.error)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
