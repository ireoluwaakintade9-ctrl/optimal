import 'package:cloud_firestore/cloud_firestore.dart';

class ResearchSource {
  const ResearchSource({
    required this.id,
    required this.title,
    required this.author,
    required this.year,
    required this.type,
    required this.url,
    required this.notes,
    required this.keyFinding,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String author;
  final String year;
  final String type;
  final String url;
  final String notes;
  final String keyFinding;
  final DateTime? updatedAt;

  factory ResearchSource.fromSnapshot(
    QueryDocumentSnapshot<Map<String, dynamic>> snapshot,
  ) => ResearchSource.fromData(snapshot.id, snapshot.data());

  factory ResearchSource.fromData(String id, Map<String, dynamic> data) {
    final updatedAt = data['updatedAt'];
    return ResearchSource(
      id: id,
      title: data['title'] as String? ?? '',
      author: data['author'] as String? ?? '',
      year: data['year'] as String? ?? '',
      type: data['type'] as String? ?? 'Other',
      url: data['url'] as String? ?? '',
      notes: data['notes'] as String? ?? '',
      keyFinding: data['keyFinding'] as String? ?? '',
      updatedAt: updatedAt is Timestamp ? updatedAt.toDate() : null,
    );
  }
}
