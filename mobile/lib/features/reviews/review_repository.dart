import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => ReviewRepository(ref.watch(apiClientProvider)),
);

final propertyReviewsProvider = FutureProvider.family<List<Review>, String>(
  (ref, propertyId) => ref.watch(reviewRepositoryProvider).byProperty(propertyId),
);

class Review {
  Review({
    required this.id,
    required this.rating,
    required this.createdAt,
    this.cleanliness, this.location, this.communication, this.value,
    this.comment, this.reply,
    this.firstName, this.lastName, this.avatarUrl,
  });
  final String id;
  final num rating;
  final num? cleanliness;
  final num? location;
  final num? communication;
  final num? value;
  final String? comment;
  final String? reply;
  final String? firstName;
  final String? lastName;
  final String? avatarUrl;
  final DateTime createdAt;

  String get author => [firstName, lastName].whereType<String>().join(' ').trim().isEmpty
      ? 'Utilisateur LuxDar' : '${firstName ?? ''} ${lastName ?? ''}'.trim();

  factory Review.fromJson(Map<String, dynamic> j) => Review(
    id: j['id'] as String,
    rating: j['rating'] as num,
    cleanliness:   j['cleanliness']   as num?,
    location:      j['location']      as num?,
    communication: j['communication'] as num?,
    value:         j['value']         as num?,
    comment: j['comment'] as String?,
    reply: j['reply'] as String?,
    firstName: j['first_name'] as String?,
    lastName: j['last_name'] as String?,
    avatarUrl: j['avatar_url'] as String?,
    createdAt: DateTime.parse(j['created_at'] as String),
  );
}

class ReviewRepository {
  ReviewRepository(this._api);
  final ApiClient _api;

  Future<List<Review>> byProperty(String id) async {
    final r = await _api.dio.get('/reviews/property/$id');
    return (r.data['data'] as List)
        .map((e) => Review.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Review> create({
    required String propertyId,
    required double rating,
    double? cleanliness, double? location, double? communication, double? value,
    String? comment,
  }) async {
    final r = await _api.dio.post('/reviews', data: {
      'propertyId': propertyId,
      'rating': rating,
      'cleanliness': cleanliness,
      'location': location,
      'communication': communication,
      'value': value,
      'comment': comment,
    });
    return Review.fromJson(Map<String, dynamic>.from(r.data['data']));
  }
}
