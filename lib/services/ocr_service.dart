import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrExtractionResult {
  const OcrExtractionResult({
    required this.fullText,
    this.identification,
    this.monetaryValue,
    this.contextValue,
  });

  final String fullText;
  final String? identification;
  final String? monetaryValue;
  final String? contextValue;

  bool get hasAnyMatch =>
      identification != null || monetaryValue != null || contextValue != null;
}

class OcrService {
  OcrService()
    : _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _textRecognizer;

  static final RegExp _identificationRegex = RegExp(r'\b\d{10,13}\b');
  static final RegExp _moneyRegex = RegExp(
    r'(?:\$|\bUSD\s*)?\s*\d{1,3}(?:[.,]\d{3})*(?:[.,]\d{2})\b|(?:\$|\bUSD\s*)?\s*\d+[.,]\d{2}\b',
    caseSensitive: false,
  );
  static final RegExp _totalKeywordRegex = RegExp(
    r'\b(TOTAL|NETO)\b',
    caseSensitive: false,
  );

  Future<OcrExtractionResult> processImage(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final recognizedText = await _textRecognizer.processImage(inputImage);
    final lines = _extractLines(recognizedText);
    final fullText = recognizedText.text.trim();

    return OcrExtractionResult(
      fullText: fullText,
      identification: extractIdentification(fullText),
      monetaryValue: extractMonetaryValue(fullText),
      contextValue: extractValueByContext(lines),
    );
  }

  String? extractIdentification(String text) {
    return _identificationRegex.firstMatch(text)?.group(0);
  }

  String? extractMonetaryValue(String text) {
    final matches = _moneyRegex.allMatches(text).map((match) {
      return _cleanValue(match.group(0));
    }).whereType<String>();

    if (matches.isEmpty) return null;

    return matches.reduce((current, next) {
      final currentAmount = _parseMoney(current);
      final nextAmount = _parseMoney(next);
      return nextAmount > currentAmount ? next : current;
    });
  }

  String? extractValueByContext(List<String> lines) {
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index].trim();
      if (!_totalKeywordRegex.hasMatch(line)) continue;

      final valueInSameLine = _extractAfterKeyword(line);
      if (valueInSameLine != null) return valueInSameLine;

      if (index + 1 < lines.length) {
        final valueBelow = _extractFirstUsefulValue(lines[index + 1]);
        if (valueBelow != null) return valueBelow;
      }
    }

    return null;
  }

  List<String> _extractLines(RecognizedText recognizedText) {
    final lines = <String>[];

    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final text = line.text.trim();
        if (text.isNotEmpty) lines.add(text);
      }
    }

    if (lines.isNotEmpty) return lines;

    return recognizedText.text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  String? _extractAfterKeyword(String line) {
    final keywordMatch = _totalKeywordRegex.firstMatch(line);
    if (keywordMatch == null) return null;

    final textAfterKeyword = line.substring(keywordMatch.end).trim();
    if (textAfterKeyword.isEmpty) return null;

    return _extractFirstUsefulValue(textAfterKeyword);
  }

  String? _extractFirstUsefulValue(String text) {
    final moneyMatch = _moneyRegex.firstMatch(text);
    if (moneyMatch != null) return _cleanValue(moneyMatch.group(0));

    final textMatch = RegExp(
      r'[A-Z0-9][A-Z0-9\s.,$-]{1,}',
      caseSensitive: false,
    ).firstMatch(text.trim());
    return _cleanValue(textMatch?.group(0));
  }

  String? _cleanValue(String? value) {
    final cleaned = value?.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned == null || cleaned.isEmpty) return null;
    return cleaned;
  }

  double _parseMoney(String value) {
    final normalized = value
        .replaceAll(RegExp(r'[^\d.,]'), '')
        .replaceAll(',', '')
        .trim();
    return double.tryParse(normalized) ?? 0;
  }

  void dispose() {
    _textRecognizer.close();
  }
}
