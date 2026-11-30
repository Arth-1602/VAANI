import 'package:flutter/foundation.dart';

import '../models/conversation_turn.dart';
import '../models/language_spec.dart';

class VaaniAppState extends ChangeNotifier {
  LanguageSpec _personALanguage = LanguageSpec.hindi;
  LanguageSpec _personBLanguage = LanguageSpec.english;
  bool _autoPlayAudio = true;
  double _speechRate = 1.0;
  final List<ConversationTurn> _turns = [];

  LanguageSpec get personALanguage => _personALanguage;
  LanguageSpec get personBLanguage => _personBLanguage;
  bool get autoPlayAudio => _autoPlayAudio;
  double get speechRate => _speechRate;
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

  void addTurn(ConversationTurn turn) {
    _turns.add(turn);
    notifyListeners();
  }

  void clearConversation() {
    if (_turns.isEmpty) return;
    _turns.clear();
    notifyListeners();
  }
}

