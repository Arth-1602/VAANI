import 'package:flutter/foundation.dart';

import '../models/conversation_turn.dart';
import '../models/language_spec.dart';
import '../utils/constants.dart';

class VaaniAppState extends ChangeNotifier {
  LanguageSpec _personALanguage = LanguageSpec.hindi;
  LanguageSpec _personBLanguage = LanguageSpec.english;
  bool _autoPlayAudio = true;
  double _speechRate = 1.0;
  String _backendUrl = AppConstants.defaultBackendUrl;
  final List<ConversationTurn> _turns = [];

  LanguageSpec get personALanguage => _personALanguage;
  LanguageSpec get personBLanguage => _personBLanguage;
  bool get autoPlayAudio => _autoPlayAudio;
  double get speechRate => _speechRate;
  String get backendUrl => _backendUrl;
  List<ConversationTurn> get turns => List.unmodifiable(_turns);

  void setPersonALanguage(LanguageSpec language) {
    if (_personALanguage.code == language.code) return;
    if (_personBLanguage.code == language.code) {
      _personBLanguage = _personALanguage;
    }
    _personALanguage = language;
    notifyListeners();
  }

  void setPersonBLanguage(LanguageSpec language) {
    if (_personBLanguage.code == language.code) return;
    if (_personALanguage.code == language.code) {
      _personALanguage = _personBLanguage;
    }
    _personBLanguage = language;
    notifyListeners();
  }

  void swapLanguages() {
    final temp = _personALanguage;
    _personALanguage = _personBLanguage;
    _personBLanguage = temp;
    notifyListeners();
  }

  void setAutoPlayAudio(bool value) {
    if (_autoPlayAudio == value) return;
    _autoPlayAudio = value;
    notifyListeners();
  }

  void setSpeechRate(double rate) {
    if (_speechRate == rate) return;
    _speechRate = rate;
    notifyListeners();
  }

  void setBackendUrl(String url) {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty || cleaned == _backendUrl) return;
    _backendUrl = cleaned;
    notifyListeners();
  }

  void addTurn(ConversationTurn turn) {
    _turns.add(turn);
    notifyListeners();
  }

  void updateTurn(
    String id,
    ConversationTurn Function(ConversationTurn current) updater,
  ) {
    final index = _turns.indexWhere((t) => t.id == id);
    if (index == -1) return;
    _turns[index] = updater(_turns[index]);
    notifyListeners();
  }

  void clearConversation() {
    if (_turns.isEmpty) return;
    _turns.clear();
    notifyListeners();
  }
}
