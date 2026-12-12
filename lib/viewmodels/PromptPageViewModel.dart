//Adam Montgomery 12/5/2026
//This file was created with the help of Claude code!

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:tether_social/models/Prompt.dart';
import 'package:tether_social/models/Response.dart';
import 'package:tether_social/services/PromptService.dart';
import 'package:tether_social/services/AuthService.dart';


class PromptPageViewModel extends ChangeNotifier {
  final PromptService _promptService;
  final AuthService _auth;
  PromptPageViewModel(this._promptService, this._auth);

  /// How many responses to fetch per page.
  static const int responseAmountPerBatch = 20;

  final List<Response> _responses = []; // everyone else's responses
  final List<Response> _myResponses = []; // the signed-in user's responses
  Prompt? _activePrompt;
  String? _cursor;
  bool _hasMore = true;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  /// Just a fancy wordy getter
  List<Response> get responses => List.unmodifiable(_responses);

  /// The signed-in user's own responses to the active prompt, newest first.
  /// Kept separate from [responses] so they can be shown (and deleted) on their own.
  List<Response> get myResponses => List.unmodifiable(_myResponses);

  Prompt? get activePrompt => _activePrompt;

  /// First letter of the user's display name, for their avatar bubble.
  String get myInitial {
    final name = _auth.currentUser?.displayName.trim() ?? '';
    return name.isEmpty ? '?' : name[0].toUpperCase();
  }

  /// True while the prompt or a batch of responses is being downloaded.
  bool get isLoading => _isLoading;

  /// True while a new response is being uploaded; the view should disable Send.
  bool get isSubmitting => _isSubmitting;

  /// False once the end of the feed has been reached.
  bool get hasMore => _hasMore;

  String? get errorMessage => _errorMessage;

  /// Loads the active prompt, then the first page of its responses.
  /// Use this when the page opens and for pull to refresh, so a newly
  /// activated prompt is picked up.
  Future<void> load() async {
    await loadPrompt();
    await Future.wait([refresh(), _loadMyResponses()]);
  }

  /// Loads the user's own responses (all of them; one person won't have many).
  Future<void> _loadMyResponses() async {
    final prompt = _activePrompt;
    final userId = _auth.currentUser?.uid;
    _myResponses.clear();
    if (prompt == null || userId == null) return;
    try {
      _myResponses.addAll(
        await _promptService.fetchResponsesByPoster(userId, prompt.promptId),
      );
    } catch (e) {
      _errorMessage = "Couldn't load your responses.";
      debugPrint('PromptPageViewModel my-responses error: $e');
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadPrompt() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _activePrompt = await _promptService.downloadPrompt();
    } catch (e) {
      _errorMessage = "Couldn't load prompt.";
      debugPrint('PromptPageViewModel load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Downloads the next page of responses to the active prompt.
  Future<void> loadMoreResponses() async {
    final prompt = _activePrompt;
    if (_isLoading || !_hasMore || prompt == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final List<Response> batch = await _promptService.downloadResponseBatch(
        limit: responseAmountPerBatch,
        startAfterResponseId: _cursor,
        promptId: prompt.promptId,
      );

      // The user's own responses are shown in their own section, so leave
      // them out here. The cursor still comes from the unfiltered batch.
      final userId = _auth.currentUser?.uid;
      _responses.addAll(batch.where((r) => r.responderId != userId));
      if (batch.isNotEmpty) _cursor = batch.last.responseId;
      _hasMore = batch.length == responseAmountPerBatch;
    } catch (e) {
      _errorMessage = "Couldn't load responses. Check your connection and try again.";
      debugPrint('PromptPageViewModel load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clears the responses and loads them again from the first page.
  Future<void> refresh() async {
    if (_isLoading) return;
    _responses.clear();
    _cursor = null;
    _hasMore = true;
    await loadMoreResponses();
  }

  /// Posts a new response to the active prompt and adds it to [myResponses].
  Future<void> addResponse(String responseText) async {
    final prompt = _activePrompt;
    final text = responseText.trim();
    if (_isSubmitting || prompt == null || text.isEmpty) return;

    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      _errorMessage = "No authenticated user found! Please retry or signout.";
      notifyListeners();
      return;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await _promptService.uploadResponse(
        promptId: prompt.promptId,
        responderId: userId,
        responseText: text,
      );
      _myResponses.insert(0, response);
    } catch (e) {
      _errorMessage = "Couldn't upload response. Check your connection and try again.";
      debugPrint('PromptPageViewModel upload error: $e');
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> deleteResponse(Response response) async {
    final prompt = _activePrompt;
    if (prompt == null) return;

    final userId = _auth.currentUser?.uid;
    if (userId == null || userId != response.responderId) {
      _errorMessage = "You are not authorized to delete this response.";
      notifyListeners();
      return;
    }
    try {
      await _promptService.deleteResponse(response.responseId, prompt.promptId);
      _myResponses.removeWhere((r) => r.responseId == response.responseId);
      notifyListeners();
    } catch (e) {
      _errorMessage = "Couldn't delete response. Check your connection and try again.";
      debugPrint('PromptPageViewModel delete error: $e');
      notifyListeners();
    }
  }

  bool _isDisposed = false;

  /// Downloads can finish after the page closes; ignore their updates
  /// instead of crashing.
  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
