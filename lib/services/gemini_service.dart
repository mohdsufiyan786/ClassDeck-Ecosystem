import 'dart:typed_data';

import 'package:google_generative_ai/google_generative_ai.dart';

import '../core/constants/app_secrets.dart';

class GeminiService {
  static const List<String> _modelFallbackOrder = <String>[
    'gemini-2.0-flash',
    'gemini-2.0-flash-lite',
    'gemini-2.5-flash',
    'gemini-2.5-flash-lite',
    'gemini-1.5-flash-latest',
    'gemini-1.5-flash',
    'gemini-1.5-pro-latest',
    'gemini-1.0-pro',
  ];

  void _ensureConfigured() {
    if (AppSecrets.geminiApiKey.isEmpty) {
      throw StateError(
        'Gemini API key is not set. Update `AppSecrets.geminiApiKey`.',
      );
    }
  }

  Future<String> extractStudyTextFromPdf(Uint8List pdfBytes) async {
    _ensureConfigured();

    const prompt = '''
Extract the most important study text from this PDF for college exam prep.
Return clean plain text (no extra commentary), keep it under 12000 characters,
and preserve headings and key equations/formulas when present.
''';

    final pdfPart = DataPart('application/pdf', pdfBytes);
    final content = Content.multi([
      pdfPart,
      TextPart(prompt),
    ]);

    final resp = await _generateWithFallback([content]);
    final text = resp.text?.trim() ?? '';
    if (text.isEmpty) return '';
    return text.length > 12000 ? text.substring(0, 12000) : text;
  }

  Future<String> answerQuestion({
    required String extractedText,
    required String question,
  }) async {
    _ensureConfigured();

    final prompt = '''
You are a helpful college study assistant.
Answer the question using ONLY the extracted text below.
If the answer is not present, say "Not found in the provided notes".

Extracted notes:
$extractedText

Question: $question
''';

    final content = Content.text(prompt);
    final resp = await _generateWithFallback([content]);
    return resp.text?.trim() ?? '';
  }

  Future<String> generateBulletedSummary({
    required String extractedText,
  }) async {
    _ensureConfigured();

    final prompt = '''
Create a bulleted summary (max 10 bullets) of the extracted study notes below.
Use concise wording and include key terms.

Extracted notes:
$extractedText
''';

    final content = Content.text(prompt);
    final resp = await _generateWithFallback([content]);
    return resp.text?.trim() ?? '';
  }

  Future<String> chatReply({
    required String userMessage,
    required List<GeminiChatTurn> history,
    String? extractedText,
  }) async {
    _ensureConfigured();

    final hasPdfContext = extractedText != null && extractedText.trim().isNotEmpty;
    final pdfContext = hasPdfContext
        ? '''
Use the PDF context below when relevant:
$extractedText
'''
        : 'No PDF context is available for this chat.';

    final historyText = history.isEmpty
        ? 'No previous messages.'
        : history
            .map(
              (turn) => '${turn.isUser ? 'User' : 'Assistant'}: ${turn.text}',
            )
            .join('\n');

    final prompt = '''
You are ClassDeck AI, a friendly, intelligent, and accurate college study assistant.
Keep answers concise, clear, and practical.
If the user asks something not present in provided PDF context, answer from general study knowledge and mention when it is outside PDF context.

$pdfContext

Conversation history:
$historyText

Latest user message:
$userMessage
''';

    final content = Content.text(prompt);
    final resp = await _generateWithFallback([content]);
    return resp.text?.trim() ?? '';
  }

  Future<GenerateContentResponse> _generateWithFallback(
    List<Content> contents,
  ) async {
    Exception? lastError;
    for (final modelName in _modelFallbackOrder) {
      final model = GenerativeModel(
        model: modelName,
        apiKey: AppSecrets.geminiApiKey,
      );
      try {
        return await model.generateContent(contents);
      } catch (e) {
        final msg = e.toString().toLowerCase();
        final isModelOrMethodIssue = msg.contains('not found') ||
            msg.contains('unsupported') ||
            msg.contains('listmodels') ||
            msg.contains('model');

        if (!isModelOrMethodIssue) rethrow;
        lastError = Exception('Model `$modelName` unavailable: $e');
      }
    }
    throw lastError ??
        Exception(
          'No compatible Gemini model found for this API key. Try a new AI Studio key.',
        );
  }
}

class GeminiChatTurn {
  final bool isUser;
  final String text;

  const GeminiChatTurn({
    required this.isUser,
    required this.text,
  });
}

