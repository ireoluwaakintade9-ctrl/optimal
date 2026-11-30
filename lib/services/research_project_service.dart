import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/research_project.dart';

class ResearchProjectService {
  ResearchProjectService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> _projectsForCurrentUser() {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to use Research.');
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('research_projects');
  }

  Stream<List<ResearchProject>> watchProjects() {
    return _projectsForCurrentUser()
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(ResearchProject.fromSnapshot)
              .toList(growable: false),
        );
  }

  Future<String> createProject({
    required String title,
    required String topic,
    required String discipline,
    required String curriculumContext,
    required String supervisor,
    required String researchQuestion,
    required String aim,
    required String expectedMetric,
    required List<String> objectives,
    required String methodology,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to save a research project.');

    final document = _projectsForCurrentUser().doc();
    await document.set({
      'ownerUid': user.uid,
      'title': title.trim(),
      'topic': topic.trim(),
      'discipline': discipline.trim(),
      'curriculumContext': curriculumContext.trim(),
      'supervisor': supervisor.trim(),
      'researchQuestion': researchQuestion.trim(),
      'aim': aim.trim(),
      'expectedMetric': expectedMetric.trim(),
      'objectives': objectives,
      'methodology': methodology.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return document.id;
  }

  Future<void> updateProject({
    required String id,
    required String title,
    required String topic,
    required String discipline,
    required String curriculumContext,
    required String supervisor,
    required String researchQuestion,
    required String aim,
    required String expectedMetric,
    required List<String> objectives,
    required String methodology,
  }) async {
    await _projectsForCurrentUser().doc(id).update({
      'title': title.trim(),
      'topic': topic.trim(),
      'discipline': discipline.trim(),
      'curriculumContext': curriculumContext.trim(),
      'supervisor': supervisor.trim(),
      'researchQuestion': researchQuestion.trim(),
      'aim': aim.trim(),
      'expectedMetric': expectedMetric.trim(),
      'objectives': objectives,
      'methodology': methodology.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> savePlanningNotes({required String id, required String notes}) =>
      _projectsForCurrentUser().doc(id).update({
        'planningNotes': notes.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> saveProtocolNotes({required String id, required String notes}) =>
      _projectsForCurrentUser().doc(id).update({
        'protocolNotes': notes.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> saveSupervisorBrief({
    required String id,
    required String notes,
  }) => _projectsForCurrentUser().doc(id).update({
    'supervisorBriefNotes': notes.trim(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> saveDataInstrument({
    required String id,
    required String notes,
  }) => _projectsForCurrentUser().doc(id).update({
    'dataInstrumentNotes': notes.trim(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<ResearchProject?> getProject(String id) async {
    final snapshot = await _projectsForCurrentUser().doc(id).get();
    final data = snapshot.data();
    return data == null ? null : ResearchProject.fromData(snapshot.id, data);
  }

  Future<void> deleteProject(String id) async {
    final project = _projectsForCurrentUser().doc(id);
    final sources = project.collection('sources');
    const batchSize = 400;
    while (true) {
      final snapshot = await sources.limit(batchSize).get();
      if (snapshot.docs.isEmpty) break;
      final batch = _firestore.batch();
      for (final source in snapshot.docs) {
        batch.delete(source.reference);
      }
      await batch.commit();
      if (snapshot.docs.length < batchSize) break;
    }
    await project.delete();
  }
}
