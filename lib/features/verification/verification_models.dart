/// Admin-configured document a technician uploads for verification
/// (GET /verification-documents/requirements).
class VerificationRequirement {
  final String code;
  final String name;
  final String description;
  final bool isRequired;
  final bool requiresBothSides;

  const VerificationRequirement({
    required this.code,
    required this.name,
    required this.description,
    required this.isRequired,
    required this.requiresBothSides,
  });

  factory VerificationRequirement.fromJson(Map<String, dynamic> json) =>
      VerificationRequirement(
        code: json['code']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        isRequired: json['isRequired'] != false,
        // Schema field is requiresFrontAndBack
        requiresBothSides:
            json['requiresFrontAndBack'] == true ||
            json['requiresBothSides'] == true,
      );
}

/// A document the technician already submitted (profileDetail.verificationDocuments).
class SubmittedDocument {
  final String code;
  final String number;
  final String status; // pending | approved | rejected
  final String reviewNotes;

  const SubmittedDocument({
    required this.code,
    required this.number,
    required this.status,
    required this.reviewNotes,
  });

  factory SubmittedDocument.fromJson(Map<String, dynamic> json) =>
      SubmittedDocument(
        code: json['documentCode']?.toString() ?? '',
        number: json['documentNumber']?.toString() ?? '',
        status: json['status']?.toString() ?? 'pending',
        reviewNotes: json['reviewNotes']?.toString() ?? '',
      );
}

class SubscriptionPlan {
  final String id;
  final String name;
  final String description;
  final num price;
  final int durationDays;
  final List<String> features;

  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.durationDays,
    required this.features,
  });

  bool get isFree => price <= 0;

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) =>
      SubscriptionPlan(
        id: json['_id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        price: num.tryParse(json['price']?.toString() ?? '') ?? 0,
        durationDays:
            int.tryParse(json['durationDays']?.toString() ?? '') ?? 30,
        features: json['features'] is List
            ? (json['features'] as List).map((e) => e.toString()).toList()
            : const [],
      );
}

/// GET /subscriptions/my: subscription state, verification status, plans.
class TechnicianSubscription {
  final String verificationStatus;
  final String status; // active | expired | none ...
  final String planName;
  final int daysRemaining;
  final DateTime? endDate;
  final List<SubscriptionPlan> plans;

  const TechnicianSubscription({
    required this.verificationStatus,
    required this.status,
    required this.planName,
    required this.daysRemaining,
    required this.endDate,
    required this.plans,
  });

  bool get isActive => status == 'active';
  bool get isVerified => verificationStatus == 'approved';

  factory TechnicianSubscription.fromJson(Map<String, dynamic> json) {
    final sub = json['subscription'] is Map
        ? Map<String, dynamic>.from(json['subscription'])
        : <String, dynamic>{};
    return TechnicianSubscription(
      verificationStatus: json['verificationStatus']?.toString() ?? '',
      status: sub['status']?.toString() ?? 'none',
      planName: sub['planName']?.toString() ?? '',
      daysRemaining: int.tryParse(sub['daysRemaining']?.toString() ?? '') ?? 0,
      endDate: DateTime.tryParse(sub['endDate']?.toString() ?? '')?.toLocal(),
      plans: json['plans'] is List
          ? (json['plans'] as List)
                .whereType<Map>()
                .map(
                  (e) =>
                      SubscriptionPlan.fromJson(Map<String, dynamic>.from(e)),
                )
                .where((p) => p.id.isNotEmpty)
                .toList()
          : const [],
    );
  }
}
