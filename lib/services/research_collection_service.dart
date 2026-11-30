import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/research_project.dart';

class ResearchCollectionService {
  ResearchCollectionService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String _codeFor(ResearchProject project) => project.publicStudyCode.isNotEmpty
      ? project.publicStudyCode
      : 'OPT${project.id.substring(0, 8).toUpperCase()}';

  CollectionReference<Map<String, dynamic>> get _studies =>
      _firestore.collection('public_research_studies');

  Future<String> openStudy(ResearchProject project) async {
    final user = _auth.currentUser;
    if (user == null)
      throw StateError('Sign in to open participant collection.');
    final code = _codeFor(project);
    final batch = _firestore.batch();
    batch.set(
      _firestore
          .collection('users')
          .doc(user.uid)
          .collection('research_projects')
          .doc(project.id),
      {'publicStudyCode': code, 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
    batch.set(_studies.doc(code), {
      'ownerUid': user.uid,
      'projectId': project.id,
      'title': project.title,
      'topic': project.topic,
      'isOpen': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
    return code;
  }

  Future<void> setStudyOpen(String code, bool isOpen) => _studies
      .doc(code)
      .update({'isOpen': isOpen, 'updatedAt': FieldValue.serverTimestamp()});

  Future<Map<String, dynamic>?> getOpenStudy(String code) async {
    final snapshot = await _studies.doc(code.trim().toUpperCase()).get();
    final data = snapshot.data();
    return data != null && data['isOpen'] == true ? data : null;
  }

  Future<Map<String, dynamic>?> getStudy(String code) async =>
      (await _studies.doc(code.trim().toUpperCase()).get()).data();

  Stream<QuerySnapshot<Map<String, dynamic>>> watchResponses(String code) =>
      _studies
          .doc(code)
          .collection('responses')
          .orderBy('submittedAt', descending: true)
          .snapshots();

  Future<void> submitResponse({
    required String code,
    required String level,
    required String programme,
    required String frequency,
    required List<String> activities,
    required String guidance,
    required String planningSupport,
    required String understandingSupport,
    required String experience,
  }) => _studies.doc(code.trim().toUpperCase()).collection('responses').add({
    'consent': true,
    'level': level.trim(),
    'programme': programme.trim(),
    'frequency': frequency,
    'activities': activities,
    'guidance': guidance,
    'planningSupport': planningSupport,
    'understandingSupport': understandingSupport,
    'experience': experience.trim(),
    'submittedAt': FieldValue.serverTimestamp(),
  });
}
