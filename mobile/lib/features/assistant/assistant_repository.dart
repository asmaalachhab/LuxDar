import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../shared/models/property.dart';

final assistantRepositoryProvider = Provider<AssistantRepository>(
  (ref) => AssistantRepository(ref.watch(apiClientProvider)),
);

class AssistantResponse {
  AssistantResponse({
    required this.answer,
    required this.filters,
    required this.properties,
    this.lead,
  });

  final String answer;
  final Map<String, dynamic> filters;
  final List<PropertyListItem> properties;
  final Map<String, dynamic>? lead;

  factory AssistantResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    return AssistantResponse(
      answer: (data['answer'] as String?) ?? '',
      filters: Map<String, dynamic>.from(data['filters'] as Map? ?? {}),
      properties: ((data['properties'] as List?) ?? [])
          .map((e) => PropertyListItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      lead: data['lead'] is Map ? Map<String, dynamic>.from(data['lead'] as Map) : null,
    );
  }
}

class CrmLead {
  CrmLead({
    required this.id,
    required this.status,
    this.city,
    this.budgetMax,
    this.queryText,
    this.createdAt,
  });

  final String id;
  final String status;
  final String? city;
  final num? budgetMax;
  final String? queryText;
  final DateTime? createdAt;

  factory CrmLead.fromJson(Map<String, dynamic> json) => CrmLead(
        id: json['id'] as String,
        status: (json['status'] as String?) ?? 'new',
        city: json['city'] as String?,
        budgetMax: json['budget_max'] as num?,
        queryText: json['query_text'] as String?,
        createdAt: json['created_at'] == null ? null : DateTime.tryParse(json['created_at'] as String),
      );
}

class AssistantRepository {
  AssistantRepository(this._api);
  final ApiClient _api;

  Future<AssistantResponse> chat(String message) async {
    final r = await _api.dio.post('/ai/chat', data: {'message': message});
    return AssistantResponse.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  Future<List<PropertyListItem>> recommendations({String? prompt}) async {
    final r = await _api.dio.get('/ai/recommendations', queryParameters: {'q': prompt});
    final data = r.data['data'] as Map<String, dynamic>;
    return ((data['properties'] as List?) ?? [])
        .map((e) => PropertyListItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<CrmLead>> leads() async {
    final r = await _api.dio.get('/ai/leads');
    return ((r.data['data'] as List?) ?? [])
        .map((e) => CrmLead.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
