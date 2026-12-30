import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class SalvageService {
  static final db = FirebaseFirestore.instance;
  static final auth = FirebaseAuth.instance;
  static final storage = FirebaseStorage.instance;

  static Future<void> signInYard({
    required String email,
    required String password,
  }) async {
    final credential = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase Auth signed in no user.');
    }

    final yard = await db.collection('salvage_yards').doc(user.uid).get();
    if (!yard.exists) {
      await auth.signOut();
      throw StateError('لا يوجد تشليح مرتبط بهذا الحساب.');
    }
  }

  static Future<void> registerYard({
    required String ownerName,
    required String name,
    required String city,
    required String phone,
    required String address,
    required String email,
    required String password,
  }) async {
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase Auth created no user.');
    }

    try {
      await user.updateDisplayName(ownerName.trim());
      await db.collection('salvage_yards').doc(user.uid).set({
        'name': name.trim(),
        'city': city.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'approved': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      await user.delete();
      rethrow;
    }
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> getYards() {
    return db
        .collection('salvage_yards')
        .where('approved', isEqualTo: true)
        .snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> getParts() {
    return db
        .collection('salvage_parts')
        .where('approved', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  static Future<void> addPart({
    required String name,
    required String car,
    required String price,
    Uint8List? imageBytes,
    String? imageContentType,
  }) async {
    final user = auth.currentUser;
    if (user == null) throw StateError('سجل دخولك أولاً');

    final yard = await db.collection('salvage_yards').doc(user.uid).get();
    if (!yard.exists) {
      throw StateError('لا يوجد تشليح مرتبط بهذا الحساب.');
    }

    final part = db.collection('salvage_parts').doc();
    String? imageUrl;
    if (imageBytes != null) {
      final image = storage.ref('salvage_parts/${user.uid}/${part.id}');
      final uploaded = await image.putData(
        imageBytes,
        SettableMetadata(
          contentType: imageContentType ?? 'image/jpeg',
        ),
      );
      imageUrl = await uploaded.ref.getDownloadURL();
    }

    final yardData = yard.data()!;
    await part.set({
      'yardId': user.uid,
      'yardName': yardData['name'],
      'city': yardData['city'],
      'name': name.trim(),
      'car': car.trim(),
      'price': price.trim(),
      'imageUrl': imageUrl,
      'approved': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
