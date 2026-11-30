import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ClassService {
  ClassService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _classes =>
      _firestore.collection('classes');

  Stream<QuerySnapshot<Map<String, dynamic>>> watchPublishedClasses() =>
      _classes.where('published', isEqualTo: true).snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> watchTeacherClasses() {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to view your classes.');
    return _classes.where('teacherId', isEqualTo: user.uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchTeacherEnrollments() {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to view students.');
    return _firestore
        .collectionGroup('enrollments')
        .where('teacherId', isEqualTo: user.uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchClassStudents(
    String classId,
  ) => _classes.doc(classId).collection('enrollments').snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> watchClassAnnouncements(
    String classId,
  ) => _classes
      .doc(classId)
      .collection('announcements')
      .orderBy('createdAt', descending: true)
      .snapshots();
  Stream<QuerySnapshot<Map<String, dynamic>>> watchMyClasses() {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to view your classes.');
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('enrolled_classes')
        .snapshots();
  }

  Future<bool> isEnrolled(String classId) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to check enrollment.');
    final enrollment = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('enrolled_classes')
        .doc(classId)
        .get();
    return enrollment.exists;
  }

  Future<String> createClassDraft({
    required String title,
    required String description,
    required String educationLevel,
    required String subject,
    required String course,
    required String topic,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in before publishing.');
    final profile = await _firestore.collection('users').doc(user.uid).get();
    if (profile.data()?['role'] != 'Teacher') {
      throw StateError('Complete a teacher profile before publishing a class.');
    }

    final document = _classes.doc();
    await document.set({
      'title': title.trim(),
      'description': description.trim(),
      'educationLevel': educationLevel,
      'subject': subject.trim(),
      'course': course.trim(),
      'topic': topic.trim(),
      'teacherId': user.uid,
      'teacherName': profile.data()?['name'] ?? user.displayName ?? 'Teacher',
      'published': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return document.id;
  }

  Future<void> publishClass(
    String classId, {
    String? recordingPath,
    String? thumbnailPath,
    List<Map<String, dynamic>> materials = const [],
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in before publishing.');

    final updates = <String, dynamic>{
      'published': true,
      'publishedAt': FieldValue.serverTimestamp(),
    };
    if (recordingPath != null) updates['recordingPath'] = recordingPath;
    if (thumbnailPath != null) updates['thumbnailPath'] = thumbnailPath;
    if (materials.isNotEmpty) updates['materials'] = materials;

    await _classes.doc(classId).update(updates);
  }

  Future<void> deleteClassDraft(String classId) async {
    await _classes.doc(classId).delete();
  }

  Future<void> enroll(String classId) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to enroll.');
    final classRef = _classes.doc(classId);
    final classSnapshot = await classRef.get();
    final classData = classSnapshot.data();
    if (classData == null || classData['published'] != true) {
      throw StateError('This class is no longer available.');
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    final profile = await userRef.get();
    if (profile.data()?['role'] != 'Student') {
      throw StateError('A student account is required to enroll.');
    }
    final savedName = (profile.data()?['name'] as String?)?.trim();
    final authName = user.displayName?.trim();
    final studentName = savedName?.isNotEmpty == true
        ? savedName!
        : authName?.isNotEmpty == true
        ? authName!
        : 'Student';
    final profilePhotoBase64 =
        (profile.data()?['profilePhotoBase64'] as String?)?.trim();
    final studentEnrollmentRef = userRef
        .collection('enrolled_classes')
        .doc(classId);
    final previousEnrollment = await studentEnrollmentRef.get();
    final oldEnrolledAt = previousEnrollment.data()?['enrolledAt'];
    final enrolledAt = oldEnrolledAt ?? FieldValue.serverTimestamp();

    final enrollmentData = <String, dynamic>{
      ...classData,
      'classId': classId,
      'studentId': user.uid,
      'studentName': studentName,
      if (profilePhotoBase64?.isNotEmpty == true)
        'profilePhotoBase64': profilePhotoBase64,
      'enrolledAt': enrolledAt,
    };
    final rosterData = <String, dynamic>{
      'classId': classId,
      'studentId': user.uid,
      'studentName': studentName,
      'teacherId': classData['teacherId'],
      'title': classData['title'],
      if (profilePhotoBase64?.isNotEmpty == true)
        'profilePhotoBase64': profilePhotoBase64,
      'enrolledAt': enrolledAt,
    };

    final batch = _firestore.batch();
    batch.set(studentEnrollmentRef, enrollmentData);
    batch.set(classRef.collection('enrollments').doc(user.uid), rosterData);
    await batch.commit();
  }
}
