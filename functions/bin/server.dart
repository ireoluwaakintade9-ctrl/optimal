import 'dart:io';

import 'package:firebase_functions/firebase_functions.dart';
import 'package:google_cloud_firestore/google_cloud_firestore.dart';

const _projectId = 'optimal-c9897';

Firestore _localFirestore() {
  final host = Platform.environment['FIRESTORE_EMULATOR_HOST'];

  if (Platform.environment['FUNCTIONS_EMULATOR'] != 'true' ||
      (host != '127.0.0.1:8080' && host != 'localhost:8080')) {
    throw HttpResponseException.forbidden(
      message: 'Local Firestore Emulator is not confirmed. No data was saved.',
    );
  }

  print('Using local Firestore Emulator at $host');

  return Firestore(
    settings: Settings(projectId: _projectId, host: host, ssl: false),
  );
}

void main() {
  runFunctions((firebase) {
    firebase.https.onRequest(
      name: 'hello-world',
      options: const HttpsOptions(
        cors: Cors(['*']),
        maxInstances: Instances(10),
      ),
      (request) async => Response(200, body: 'Hello from Dart Functions!'),
    );

    firebase.https.onCall(name: 'request-guardian-approval', (
      request,
      response,
    ) async {
      final userId = request.auth?.uid;
      if (userId == null) {
        throw HttpResponseException.unauthorized(
          message: 'Please sign in first.',
        );
      }

      final data = request.data;
      if (data is! Map<String, dynamic>) {
        throw HttpResponseException.badRequest(
          message: 'Guardian email is required.',
        );
      }

      final email = data['guardianEmail'];
      if (email is! String ||
          !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim())) {
        throw HttpResponseException.badRequest(
          message: 'Enter a valid guardian email address.',
        );
      }

      final firestore = _localFirestore();
      final requestDocument = firestore
          .collection('guardian_approval_requests')
          .doc(userId);

      final existingRequest = await requestDocument.get();
      if (existingRequest.data()?['status'] == 'approved') {
        throw HttpResponseException.conflict(
          message: 'This account is already approved.',
        );
      }

      await requestDocument.set({
        'childUid': userId,
        'guardianEmail': email.trim(),
        'status': 'pending',
        'requestedAt': DateTime.now().toUtc().toIso8601String(),
      });

      print('Saved local guardian request for user $userId');
      return CallableResult({'status': 'pending'});
    });

    firebase.https.onCall(name: 'get-guardian-approval-status', (
      request,
      response,
    ) async {
      final userId = request.auth?.uid;
      if (userId == null) {
        throw HttpResponseException.unauthorized(
          message: 'Please sign in first.',
        );
      }

      final firestore = _localFirestore();
      final approvalRequest = await firestore
          .collection('guardian_approval_requests')
          .doc(userId)
          .get();

      final status = approvalRequest.data()?['status'] ?? 'not_requested';
      return CallableResult({'status': status});
    });
  });
}
