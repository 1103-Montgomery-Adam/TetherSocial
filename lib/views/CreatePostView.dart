// CreatePostView.dart
// Author: Elijah 
// Date: 2026-11-28
// Edited by Elijah 2026-12-08: optional cover art picker
//
// The Upload tab in MainView: pick an audio file, add details, and post it.
// All logic lives in UploadViewModel; this file only draws the form.
import 'package:flutter/material.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/viewmodels/UploadViewModel.dart';

class CreatePostView extends StatefulWidget {
  final AuthService auth;
  const CreatePostView({super.key, required this.auth});

  @override
  State<CreatePostView> createState() => _CreatePostViewState();
}

class _CreatePostViewState extends State<CreatePostView> {
  late final UploadViewModel _viewModel = UploadViewModel(widget.auth);

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _lookingForController = TextEditingController();

  @override
  void dispose() {
    _viewModel.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _lookingForController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await _viewModel.upload(
      title: _titleController.text,
      description: _descriptionController.text,
      lookingFor: _lookingForController.text,
    );
    if (ok && mounted) {
      _titleController.clear();
      _descriptionController.clear();
      _lookingForController.clear();
      _formKey.currentState!.reset(); // clears leftover field error messages
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, child) {
        final busy = _viewModel.isBusy;

        return SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Share a track', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text('Only human-made music. Add what you\'re looking for to find collaborators.',
                        style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 24),

                    // --- A. Audio file ---
                    _audioPicker(theme, busy),
                    const SizedBox(height: 12),

                    // --- A2. Cover art (optional) ---
                    _coverPicker(theme, busy),
                    const SizedBox(height: 20),

                    // --- B. Fields ---
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _titleController,
                            enabled: !busy,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Title',
                              border: OutlineInputBorder(),
                            ),
                            validator: UploadViewModel.validateTitle,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            // The key makes the dropdown reset after a post.
                            key: ValueKey(_viewModel.genre),
                            initialValue: _viewModel.genre,
                            decoration: const InputDecoration(
                              labelText: 'Genre',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              for (final g in UploadViewModel.genres)
                                DropdownMenuItem(value: g, child: Text(g)),
                            ],
                            onChanged: busy ? null : _viewModel.setGenre,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _descriptionController,
                            enabled: !busy,
                            maxLines: 4,
                            maxLength: 500,
                            decoration: const InputDecoration(
                              labelText: 'Description (optional)',
                              alignLabelWithHint: true,
                              border: OutlineInputBorder(),
                            ),
                            validator: UploadViewModel.validateDescription,
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _lookingForController,
                            enabled: !busy,
                            decoration: const InputDecoration(
                              labelText: 'Looking for (optional)',
                              hintText: 'e.g. Need a drummer, open to remixes',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // --- C. Pledge ---
                    CheckboxListTile(
                      value: _viewModel.agreedToHumanMadePledge,
                      onChanged: busy ? null : (v) => _viewModel.setPledge(v ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                          'This track is my own, human-made work. No AI-generated audio or lyrics.'),
                    ),
                    const SizedBox(height: 12),

                    // --- D. Post button ---
                    FilledButton.icon(
                      onPressed: busy ? null : _submit,
                      icon: const Icon(Icons.upload_rounded),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('Post'),
                      ),
                    ),

                    // --- E. Status ---
                    if (_viewModel.isUploading) ...[
                      const SizedBox(height: 16),
                      LinearProgressIndicator(value: _viewModel.progress),
                      const SizedBox(height: 4),
                      Text('${(_viewModel.progress * 100).round()}%',
                          textAlign: TextAlign.center),
                    ],
                    if (_viewModel.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_viewModel.error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: theme.colorScheme.error)),
                      ),
                    if (_viewModel.successMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_viewModel.successMessage!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: theme.colorScheme.primary)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _audioPicker(ThemeData theme, bool busy) {
    if (_viewModel.isPicking) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final audio = _viewModel.audio;
    if (audio == null) {
      return OutlinedButton.icon(
        onPressed: busy ? null : _viewModel.pickAudio,
        icon: const Icon(Icons.library_music_rounded),
        label: const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Text('Choose audio file'),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(Icons.music_note_rounded, color: theme.colorScheme.primary),
        title: Text(audio.fileName, overflow: TextOverflow.ellipsis),
        subtitle: Text(audio.sizeLabel),
        trailing: IconButton(
          tooltip: 'Remove',
          icon: const Icon(Icons.close_rounded),
          onPressed: busy ? null : _viewModel.removeAudio,
        ),
      ),
    );
  }

  Widget _coverPicker(ThemeData theme, bool busy) {
    if (_viewModel.isPickingCover) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final cover = _viewModel.cover;
    if (cover == null) {
      return OutlinedButton.icon(
        onPressed: busy ? null : _viewModel.pickCover,
        icon: const Icon(Icons.image_rounded),
        label: const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text('Add cover art (optional)'),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.memory(cover.bytes, width: 48, height: 48, fit: BoxFit.cover),
        ),
        title: Text(cover.fileName, overflow: TextOverflow.ellipsis),
        subtitle: const Text('Cover art'),
        trailing: IconButton(
          tooltip: 'Remove',
          icon: const Icon(Icons.close_rounded),
          onPressed: busy ? null : _viewModel.removeCover,
        ),
      ),
    );
  }
}
