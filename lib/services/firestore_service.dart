import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> createUser(
    String uid,
    String name,
    String email,
    String emergencyNumber,
  ) async {
    await _db.collection('users').doc(uid).set({
      'name': name,
      'email': email,
      'emergencyNumber': emergencyNumber,
      'familyId': null,
      'isDriver': false,
      'vehicleType': null,
    });
  }

  Future<void> updateDriverInfo({
    required String uid,
    required bool isDriver,
    String? vehicleType, // car | motorcycle
  }) async {
    await _db.collection('users').doc(uid).update({
      'isDriver': isDriver,
      'vehicleType': isDriver ? vehicleType : null,
    });
  }

  Future<void> createFamily(String familyId, List<String> members) async {
    await _db.collection('families').doc(familyId).set({
      'members': members,
    });
  }

  Future<void> addUserToFamily(String uid, String familyId) async {
    await _db.collection('users').doc(uid).update({
      'familyId': familyId,
    });

    await _db.collection('families').doc(familyId).update({
      'members': FieldValue.arrayUnion([uid]),
    });
  }

  Future<List<String>> getFamilyMemberIds(String familyId) async {
    final doc = await _db.collection('families').doc(familyId).get();
    final data = doc.data() ?? {};
    return List<String>.from(data['members'] ?? []);
  }

  /// Returns emergency numbers for all members in the family
  Future<List<String>> getFamilyEmergencyNumbers(String familyId) async {
    final memberIds = await getFamilyMemberIds(familyId);

    final numbers = <String>[];
    for (final uid in memberIds) {
      final userDoc = await _db.collection('users').doc(uid).get();
      final data = userDoc.data() ?? {};
      final num = (data['emergencyNumber'] ?? '').toString().trim();
      if (num.isNotEmpty) numbers.add(num);
    }
    return numbers;
  }

  /// Responders collection format:
  /// responders/{id}: { name, type, phone, lat, lng }
  Future<List<Map<String, dynamic>>> getResponders() async {
    final snap = await _db.collection('responders').get();
    return snap.docs.map((d) => d.data()).toList();
  }
}