import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import 'package:wiz_player/analytics/models/access_code_model.dart';
import 'package:wiz_player/analytics/repository/analytics_repository.dart';
import 'package:uuid/uuid.dart';

/// Manages invite-code validation and redemption.
class AccessCodeService {
  AccessCodeService._();
  static final AccessCodeService instance = AccessCodeService._();

  static const String _boxName = 'app_storage';
  static const String _keyAccessGranted = 'access_granted';
  static const String _keyUid = 'analytics_uid';
  static const String _keyUserName = 'user_name';
  static const String _keyUserDocCreated = 'user_doc_created';

  final _repo = AnalyticsRepository.instance;

  /// Returns true if the user has already redeemed a valid code.
  bool isAccessGranted() {
    final box = Hive.box(_boxName);
    return box.get(_keyAccessGranted) as bool? ?? false;
  }

  /// Returns the stored uid (or null if not yet redeemed).
  String? getUid() {
    return Hive.box(_boxName).get(_keyUid) as String?;
  }

  /// Returns the stored display name (falls back to 'WizListener').
  String getUserName() {
    return Hive.box(_boxName).get(_keyUserName) as String? ?? 'WizListener';
  }

  /// Returns true if the user document was previously created in Firestore.
  bool wasUserDocCreated() {
    final box = Hive.box(_boxName);
    return box.get(_keyUserDocCreated) as bool? ?? false;
  }

  /// Marks that the user document was created in Firestore.
  Future<void> markUserDocCreated() async {
    final box = Hive.box(_boxName);
    await box.put(_keyUserDocCreated, true);
  }

  /// Validates and redeems a code.
  /// Returns [RedeemResult] with success/error info.
  Future<RedeemResult> redeemCode(String code) async {
    final trimmed = code.trim().toUpperCase();

    if (trimmed.isEmpty) {
      return RedeemResult.failure('Please enter a code.');
    }

    AccessCodeModel? model;
    try {
      model = await _repo.getAccessCode(trimmed);
    } on FirebaseException catch (e) {
      return RedeemResult.failure('Connection error: ${e.message}');
    }

    if (model == null) {
      return RedeemResult.failure('Code not found. Check and try again.');
    }
    if (model.used) {
      return RedeemResult.failure('This code has already been used.');
    }

    // Generate a stable uid for this device
    final uid = const Uuid().v4();

    try {
      await _repo.redeemAccessCode(trimmed, uid);
    } on FirebaseException catch (e) {
      return RedeemResult.failure('Failed to redeem: ${e.message}');
    }

    // Persist access in Hive — this is what gates the app forever
    final box = Hive.box(_boxName);
    await box.put(_keyAccessGranted, true);
    await box.put(_keyUid, uid);
    
    // Save the label (which is the requested name) as the user name
    final userName = (model.label != null && model.label!.isNotEmpty)
        ? model.label!
        : 'WizListener';
    await box.put(_keyUserName, userName);

    // Immediately create the user document in Firestore so AccessGateWrapper sees it on cold start
    try {
      await _repo.createUserDoc(uid, userName);
      await box.put(_keyUserDocCreated, true);
    } catch (_) {
      // Fire-and-forget: if network glitch occurs, AccessGateWrapper will create it when back online
    }

    return RedeemResult.success(uid);
  }

  /// Revokes access by clearing the Hive authentication keys.
  Future<void> revokeAccess() async {
    final box = Hive.box(_boxName);
    await box.delete(_keyAccessGranted);
    await box.delete(_keyUid);
    await box.delete(_keyUserName);
    await box.delete(_keyUserDocCreated);
  }
}

class RedeemResult {
  final bool isSuccess;
  final String? uid;
  final String? error;

  const RedeemResult._({required this.isSuccess, this.uid, this.error});

  factory RedeemResult.success(String uid) =>
      RedeemResult._(isSuccess: true, uid: uid);

  factory RedeemResult.failure(String error) =>
      RedeemResult._(isSuccess: false, error: error);
}
