import 'package:cloud_firestore/cloud_firestore.dart';

class AdminService {
  AdminService._();
  static final AdminService instance = AdminService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<bool> verifyAdminPin(String pin) async {
    try {
      final doc = await _db.collection('admin').doc('config').get();
      if (!doc.exists) return false;
      final data = doc.data();
      if (data == null) return false;
      final correctPin = data['pin'] as String?;
      return pin == correctPin;
    } catch (e) {
      return false;
    }
  }
}
