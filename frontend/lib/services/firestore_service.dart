import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static CollectionReference get users => _firestore.collection('users');
  static CollectionReference get products => _firestore.collection('products');

  static Stream<DocumentSnapshot> userDocumentStream(String uid) {
    return users.doc(uid).snapshots();
  }

  static Stream<QuerySnapshot> merchantAuditLogs(String merchantUid) {
    return users
        .doc(merchantUid)
        .collection('audit_logs')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  static Future<void> addMerchantAudit(String merchantUid, String action,
      {String? notes}) {
    return users.doc(merchantUid).collection('audit_logs').add({
          'action': action,
          'notes': notes,
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  static Stream<QuerySnapshot> productStream() {
    return products.orderBy('name').snapshots();
  }
}
