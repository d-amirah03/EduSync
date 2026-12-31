import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

/// Structured response from the `generate-ai-summary` Edge Function
/// (FR-AI-01, FR-AI-02, FR-AI-03).
class AiMonthlySummaryResult {
  final String month;
  final List<String> insights;
  final Map<String, dynamic> plainTotals;

  /// `'gemini'`, `'openrouter'`, or `'fallback'` (plain totals table).
  final String provider;
  final bool cached;
  final String? message;

  const AiMonthlySummaryResult({
    required this.month,
    required this.insights,
    required this.plainTotals,
    required this.provider,
    this.cached = false,
    this.message,
  });

  bool get isAiGenerated =>
      (provider == 'gemini' || provider == 'openrouter') && insights.isNotEmpty;

  factory AiMonthlySummaryResult.fromJson(Map<String, dynamic> json) {
    final rawInsights = json['insights'];
    final parsedInsights = rawInsights is List
        ? rawInsights.map((e) => e.toString()).toList()
        : <String>[];

    return AiMonthlySummaryResult(
      month: json['month'] as String? ?? '',
      insights: parsedInsights,
      plainTotals: (json['plain_totals'] as Map<String, dynamic>?) ??
          <String, dynamic>{},
      provider: json['provider'] as String? ?? 'fallback',
      cached: json['cached'] as bool? ?? false,
      message: json['message'] as String?,
    );
  }
}

/// Service handling monthly AI attendance pattern summarization via
/// Supabase Edge Functions (keys never leave the server — NFR-AI-01).
class AiService {
  final SupabaseClient? _injectedClient;

  AiService({SupabaseClient? client}) : _injectedClient = client;

  SupabaseClient get _client => _injectedClient ?? SupabaseConfig.client;

  /// Requests the monthly attendance AI summary for [month] (`YYYY-MM`).
  ///
  /// The Edge Function automatically pseudonymizes staff names (FR-AI-02),
  /// calls Gemini Flash (primary) -> OpenRouter (backup) -> Plain Totals
  /// fallback (FR-AI-03), and caches the result in PostgreSQL.
  Future<AiMonthlySummaryResult> getMonthlySummary({
    required String month,
    bool forceRefresh = false,
    String language = 'English',
  }) async {
    try {
      final response = await _client.functions.invoke(
        'generate-ai-summary',
        body: {
          'month': month,
          'force_refresh': forceRefresh,
          'language': language,
        },
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return AiMonthlySummaryResult.fromJson(data);
      }
      return AiMonthlySummaryResult(
        month: month,
        insights: const [],
        plainTotals: const {},
        provider: 'fallback',
        message: 'Unable to parse AI summary response.',
      );
    } on FunctionException catch (e) {
      final details = e.details;
      final errorMsg = details is Map && details['error'] != null
          ? details['error'].toString()
          : (e.reasonPhrase ?? 'AI summary service unavailable.');
      return AiMonthlySummaryResult(
        month: month,
        insights: const [],
        plainTotals: const {},
        provider: 'fallback',
        message: errorMsg,
      );
    }
  }
}
