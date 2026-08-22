import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors an `access_codes/{code}` Firestore document.
class AccessCodeModel {
  final String code;
  final bool used;
  final DateTime createdAt;
  final String? label;
  final String? usedBy;
  final DateTime? usedAt;

  const AccessCodeModel({
    required this.code,
    required this.used,
    required this.createdAt,
    this.label,
    this.usedBy,
    this.usedAt,
  });

  factory AccessCodeModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return AccessCodeModel(
      code: doc.id,
      used: d['used'] as bool? ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      label: d['label'] as String?,
      usedBy: d['usedBy'] as String?,
      usedAt: (d['usedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'used': used,
        'createdAt': Timestamp.fromDate(createdAt),
        if (label != null) 'label': label,
        if (usedBy != null) 'usedBy': usedBy,
        if (usedAt != null) 'usedAt': Timestamp.fromDate(usedAt!),
      };
}
