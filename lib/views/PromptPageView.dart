//Adam Montgomery 12/5/2026
//This file was created with the help of Claude code!

import 'package:flutter/material.dart';
import 'package:tether_social/models/Response.dart';
import 'package:tether_social/theme/TetherTheme.dart';
import 'package:tether_social/viewmodels/PromptPageViewModel.dart';


class PromptPageView extends StatefulWidget {
  final PromptPageViewModel viewModel;
  const PromptPageView({super.key, required this.viewModel});

  //This guy stores stuff that must persist across view rebuilds
  @override
  State<PromptPageView> createState() => _PromptPageViewState();
}

class _PromptPageViewState extends State<PromptPageView> {
  /// Start loading more responses when the user is this close to the bottom.
  static const double _loadMoreThreshold = 300;
  static const int _maxResponseLength = 500;

  final TextEditingController _composer = TextEditingController();

  PromptPageViewModel get _viewModel => widget.viewModel;

  //This function is just automatically run on the first view build
  //Remember .load grabs the prompt AND the first batch of responses
  @override
  void initState() {
    super.initState();
    if (_viewModel.activePrompt == null) _viewModel.load();
  }

  //this function is automatically run when the view is closed
  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  //User submits a response
  //mounted essentially indicates if a view is still open or not
  Future<void> _submit() async {
    final text = _composer.text;
    if (text.trim().isEmpty) return;
    await _viewModel.addResponse(text);
    if (mounted && _viewModel.errorMessage == null) _composer.clear();
  }

  //Checks with user they want to delete
  //showDialog is a built in flutter function
  //context is the essentially the current view!
  //navigator.pop closes the dialog box
  Future<void> _confirmDelete(Response response) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: TetherColors.surface,
        title: const Text('Delete response?'),
        content: const Text("This can't be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: TetherColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _viewModel.deleteResponse(response);
  }

  //Checks against our loadMoreThreshold to paginate more responses
  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter < _loadMoreThreshold) {
      _viewModel.loadMoreResponses();
    }
    return false;
  }

  //What actually builds the view, when data changes this runs again
  //Think of this as OnAppear in SwiftUI
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) => RefreshIndicator(
          onRefresh: _viewModel.load,       //Pull to refresh functionality
          color: TetherColors.accent,
          backgroundColor: TetherColors.surface,
          child: _buildBody(context),  //comes next!
        ),
      ),
    );
  }

  //THE MEAT AND POTATOES OF THE VIEW
  //Hold the prompt, but passes it to the PromptCard widget
  //holds a composer, which handles user input.
  Widget _buildBody(BuildContext context) {
    final prompt = _viewModel.activePrompt;

    // No prompt yet so display spinner, error, or "nothing active" message.
    if (prompt == null) {
      final Widget message;
      if (_viewModel.isLoading) {
        message = const CircularProgressIndicator(color: TetherColors.accent);
      } else if (_viewModel.errorMessage != null) {
        message = _CenteredMessage(
          text: _viewModel.errorMessage!,
          actionLabel: 'Retry',
          onAction: _viewModel.load,
        );
      } else {
        message = const _CenteredMessage(
          text: 'No prompt right now. Check back soon!',
        );
      }
      //Defines where center is, given infinite scrollable view
      //SingleChildScrollView makes a single widget which is scrollable
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.maxHeight,
            child: Center(child: message),
          ),
        ),
      );
    }

    //Not permanent, remember _buildBody is what gets called on rebuilds
    final myResponses = _viewModel.myResponses;
    final responses = _viewModel.responses;

    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: ListView(      //This is kinda like a VStack from swift
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _PromptCard(text: prompt.promptText),  //pulled from below
          const SizedBox(height: 12),
          _Composer(                      //UI widget for user input
            controller: _composer,
            maxLength: _maxResponseLength,
            isSubmitting: _viewModel.isSubmitting,
            onSubmit: _submit,
          ),
          if (_viewModel.errorMessage != null) ...[   //Error message box
            const SizedBox(height: 8),
            Text(
              _viewModel.errorMessage!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: TetherColors.error),
            ),
          ],

          // ----- The user's own responses -----
          if (myResponses.isNotEmpty) ...[         //the ... is used to unpack elements
            const _SectionHeader('Your responses'),
            for (final response in myResponses)
              _ResponseBubble(
                response: response,
                isMine: true,
                initial: _viewModel.myInitial,
                onDelete: () => _confirmDelete(response),
              ),
          ],

          // ----- Everyone else's responses -----
          const _SectionHeader('All responses'),
          if (responses.isEmpty && !_viewModel.isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                myResponses.isEmpty
                    ? 'No responses yet. Be the first!'
                    : 'No one else has responded yet.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: TetherColors.textSecondary),
              ),
            ),
          for (final response in responses)
            _ResponseBubble(response: response, isMine: false),

          if (_viewModel.isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(color: TetherColors.accent),
              ),
            ),
        ],
      ),
    );
  }
}

/// The prompt itself, highlighted at the top of the page.
class _PromptCard extends StatelessWidget {
  final String text;
  const _PromptCard({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TetherColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "TODAY'S PROMPT",
            style: theme.textTheme.labelSmall?.copyWith(
              color: TetherColors.accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Text box and send button for writing a response.
class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final int maxLength;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  const _Composer({
    required this.controller,
    required this.maxLength,
    required this.isSubmitting,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: !isSubmitting,
            maxLength: maxLength,
            minLines: 1,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Write a response...',
              filled: true,
              fillColor: TetherColors.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: const BorderSide(color: TetherColors.accent),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: isSubmitting ? null : onSubmit,
          tooltip: 'Send',
          style: IconButton.styleFrom(
            backgroundColor: TetherColors.accent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: TetherColors.border,
            fixedSize: const Size(44, 44),
          ),
          icon: isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                )
              : const Icon(Icons.send_rounded, size: 20),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 4),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(color: TetherColors.textSecondary, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// One response as a text-message bubble, with a small avatar sitting on its
/// top-left corner. The user's own responses get an orange outline, their
/// initial in the avatar, and an X to delete; others are anonymous.
class _ResponseBubble extends StatelessWidget {
  static const double _avatarRadius = 13;

  final Response response;
  final bool isMine;
  final String? initial;
  final VoidCallback? onDelete;

  const _ResponseBubble({
    required this.response,
    required this.isMine,
    this.initial,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Room above and left for the avatar that overlaps the bubble's corner.
      padding: const EdgeInsets.only(top: _avatarRadius + 4, left: _avatarRadius / 2),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16, 16, isMine ? 4 : 16, 12),
            decoration: BoxDecoration(
              color: TetherColors.surface,
              // Sharp top-left corner under the avatar, like a message tail.
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              border: isMine ? Border.all(color: TetherColors.accent, width: 1.5) : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    response.responseText,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                if (isMine && onDelete != null)
                  IconButton(
                    onPressed: onDelete,
                    tooltip: 'Delete response',
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    color: TetherColors.textSecondary,
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
          ),
          Positioned(
            top: -_avatarRadius,
            left: -_avatarRadius / 2,
            child: _AvatarBubble(initial: isMine ? initial : null),
          ),
        ],
      ),
    );
  }
}

/// Small round avatar, matching the profile tab's CircleAvatar. Shows the
/// user's initial for their own responses and a generic icon for anonymous ones.
class _AvatarBubble extends StatelessWidget {
  final String? initial;
  const _AvatarBubble({this.initial});

  @override
  Widget build(BuildContext context) {
    return Container(
      // A ring in the background color separates the avatar from the bubble.
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        color: TetherColors.background,
        shape: BoxShape.circle,
      ),
      child: CircleAvatar(
        radius: _ResponseBubble._avatarRadius - 2,
        backgroundColor: initial != null ? TetherColors.accent : TetherColors.border,
        foregroundColor: Colors.white,
        child: initial != null
            ? Text(
                initial!,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              )
            : const Icon(Icons.person_rounded, size: 14),
      ),
    );
  }
}

/// Centered text with an optional button, for empty and error states.
class _CenteredMessage extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _CenteredMessage({required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: TetherColors.textSecondary),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: TetherColors.accent),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}



