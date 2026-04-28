import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  // Collection for marketplace items
  final CollectionReference items = FirebaseFirestore.instance.collection('notes');

  // CREATE
  Future<void> addItem(String title, String content, String label, String imagePath, String price, String contact) {
    return items.add({
      'title': title,
      'content': content,
      'createdAt': Timestamp.now(),
      'label': label,
      'imagePath': imagePath,
      'price': price,
      'contactInfo': contact,
      'userId': FirebaseAuth.instance.currentUser?.email,
    });
  }

  // READ
  Stream<QuerySnapshot> getItems() {
    return items.orderBy('createdAt', descending: true).snapshots();
  }

  // UPDATE
  Future<void> updateItem(String id, String title, String content, String label, String imagePath, String price, String contact) {
    return items.doc(id).update({
      'title': title,
      'content': content,
      'createdAt': Timestamp.now(),
      'label': label,
      'imagePath': imagePath,
      'price': price,
      'contactInfo': contact,
    });
  }

  // DELETE
  Future<void> deleteItem(String id) {
    return items.doc(id).delete();
  }
}