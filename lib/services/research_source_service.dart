import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/research_source.dart';

class ResearchSourceService {
  ResearchSourceService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> _sources(String projectId) {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to manage research sources.');
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('research_projects')
        .doc(projectId)
        .collection('sources');
  }

  Stream<List<ResearchSource>> watchSources(String projectId) => _sources(
    projectId,
  ).orderBy('updatedAt', descending: true).snapshots().map(
    (snapshot) => snapshot.docs
        .map(ResearchSource.fromSnapshot)
        .toList(growable: false),
  );

  Future<void> saveSource({
    required String projectId,
    String? sourceId,
    required String title,
    required String author,
    required String year,
    required String type,
    required String url,
    required String notes,
    required String keyFinding,
  }) async {
    final collection = _sources(projectId);
    final document = sourceId == null
        ? collection.doc()
        : collection.doc(sourceId);
    final data = <String, dynamic>{
      'title': title.trim(),
      'author': author.trim(),
      'year': year.trim(),
      'type': type,
      'url': url.trim(),
      'notes': notes.trim(),
      'keyFinding': keyFinding.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (sourceId == null) data['createdAt'] = FieldValue.serverTimestamp();
    await document.set(data, SetOptions(merge: true));
  }

  Future<void> deleteSource(String projectId, String sourceId) async {
    await _sources(projectId).doc(sourceId).delete();
  }
}
