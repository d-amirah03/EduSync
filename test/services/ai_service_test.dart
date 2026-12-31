import 'package:edusync/services/ai_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeFunctionsClient implements FunctionsClient {
  _FakeFunctionsClient(this._handler);

  final Future<FunctionResponse> Function(
    String functionName,
    Map<String, dynamic>? body,
  ) _handler;

  String? lastFunctionName;
  Map<String, dynamic>? lastBody;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #invoke) {
      final name = invocation.positionalArguments[0] as String;
      final body = invocation.namedArguments[#body] as Map<String, dynamic>?;
      lastFunctionName = name;
      lastBody = body;
      return _handler(name, body);
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeSupabaseClient implements SupabaseClient {
  _FakeSupabaseClient(this._functions);

  final FunctionsClient _functions;

  @override
  FunctionsClient get functions => _functions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('AiMonthlySummaryResult (FR-AI-01, FR-AI-02, FR-AI-03)', () {
    test('parses primary Gemini insights with pseudonymized staff codes', () {
      final result = AiMonthlySummaryResult.fromJson({
        'month': '2026-12',
        'provider': 'gemini',
        'cached': false,
        'insights': [
          'Staff members AKP-04, TCH-04, and TCH-05 recorded late arrivals.',
          'Staff member TCH-03 logged an early departure on Wednesday.',
          'All late arrivals for the month occurred on Wednesdays.',
        ],
        'plain_totals': {
          'total_records': 12,
          'on_time': 9,
          'late': 3,
          'early_departures': 1,
          'leave_overrides': 1,
        },
      });

      expect(result.isAiGenerated, isTrue);
      expect(result.provider, 'gemini');
      expect(result.insights.length, 3);
      expect(result.plainTotals['late'], 3);

      // PDPA 2010 privacy check (NFR-AI-04): zero real names or emails
      final combined = result.insights.join(' ').toLowerCase();
      expect(combined.contains('zanibah'), isFalse);
      expect(combined.contains('@moe-dl.edu.my'), isFalse);
      expect(combined.contains('tch-'), isTrue);
    });

    test('recognizes OpenRouter backup provider as AI-generated (FR-AI-03)',
        () {
      final result = AiMonthlySummaryResult.fromJson({
        'month': '2026-12',
        'provider': 'openrouter',
        'insights': ['TCH-01 had 100% punctuality this month.'],
        'plain_totals': {'total_records': 10},
      });

      expect(result.isAiGenerated, isTrue);
      expect(result.provider, 'openrouter');
    });

    test('treats plain totals fallback cleanly when both AI providers fail',
        () {
      final result = AiMonthlySummaryResult.fromJson({
        'month': '2026-12',
        'provider': 'fallback',
        'insights': <String>[],
        'plain_totals': {'total_records': 12, 'on_time': 9, 'late': 3},
      });

      expect(result.isAiGenerated, isFalse);
      expect(result.provider, 'fallback');
      expect(result.insights, isEmpty);
      expect(result.plainTotals['total_records'], 12);
    });
  });

  group('AiService Edge Function integration (mocked offline)', () {
    test('getMonthlySummary forwards month and force_refresh parameters',
        () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        return const FunctionResponse(
          status: 200,
          data: {
            'month': '2026-12',
            'provider': 'gemini',
            'cached': false,
            'insights': ['Insight 1', 'Insight 2', 'Insight 3'],
            'plain_totals': {'total_records': 12},
          },
        );
      });
      final service = AiService(client: _FakeSupabaseClient(fakeFunctions));

      final summary = await service.getMonthlySummary(
        month: '2026-12',
        forceRefresh: true,
      );

      expect(fakeFunctions.lastFunctionName, 'generate-ai-summary');
      expect(fakeFunctions.lastBody, {
        'month': '2026-12',
        'force_refresh': true,
        'language': 'English',
      });
      expect(summary.isAiGenerated, isTrue);
      expect(summary.insights.length, 3);
    });

    test(
        'getMonthlySummary returns cached result flag for sustainability check',
        () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        return const FunctionResponse(
          status: 200,
          data: {
            'month': '2026-12',
            'provider': 'gemini',
            'cached': true,
            'insights': ['Cached insight 1', 'Cached insight 2'],
            'plain_totals': {'total_records': 12},
          },
        );
      });
      final service = AiService(client: _FakeSupabaseClient(fakeFunctions));

      final summary = await service.getMonthlySummary(month: '2026-12');
      expect(summary.cached, isTrue);
      expect(summary.isAiGenerated, isTrue);
    });

    test('getMonthlySummary degrades to fallback on FunctionException (BR-10)',
        () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        throw const FunctionException(
          status: 503,
          details: {'error': 'Service temporarily unavailable'},
          reasonPhrase: 'Service Unavailable',
        );
      });
      final service = AiService(client: _FakeSupabaseClient(fakeFunctions));

      final summary = await service.getMonthlySummary(month: '2026-12');
      expect(summary.provider, 'fallback');
      expect(summary.isAiGenerated, isFalse);
      expect(summary.message, 'Service temporarily unavailable');
    });

    test('getMonthlySummary handles unexpected non-map response safely',
        () async {
      final fakeFunctions = _FakeFunctionsClient((name, body) async {
        return const FunctionResponse(status: 200, data: 'invalid-payload');
      });
      final service = AiService(client: _FakeSupabaseClient(fakeFunctions));

      final summary = await service.getMonthlySummary(month: '2026-12');
      expect(summary.provider, 'fallback');
      expect(summary.isAiGenerated, isFalse);
      expect(summary.message, isNotNull);
    });
  });
}
