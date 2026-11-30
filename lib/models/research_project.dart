import 'package:cloud_firestore/cloud_firestore.dart';

class ResearchProject {
  const ResearchProject({
    required this.id,
    required this.title,
    required this.topic,
    required this.discipline,
    required this.curriculumContext,
    required this.supervisor,
    required this.researchQuestion,
    required this.aim,
    required this.expectedMetric,
    required this.objectives,
    required this.methodology,
    required this.planningNotes,
    required this.protocolNotes,
    required this.supervisorBriefNotes,
    required this.dataInstrumentNotes,
    required this.publicStudyCode,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String topic;
  final String discipline;
  final String curriculumContext;
  final String supervisor;
  final String researchQuestion;
  final String aim;
  final String expectedMetric;
  final List<String> objectives;
  final String methodology;
  final String planningNotes;
  final String protocolNotes;
  final String supervisorBriefNotes;
  final String dataInstrumentNotes;
  final String publicStudyCode;
  final DateTime? updatedAt;

  factory ResearchProject.fromSnapshot(
    QueryDocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    return ResearchProject.fromData(snapshot.id, data);
  }

  factory ResearchProject.fromData(String id, Map<String, dynamic> data) {
    final rawObjectives = data['objectives'];
    final updatedAt = data['updatedAt'];

    return ResearchProject(
      id: id,
      title: data['title'] as String? ?? 'Untitled research project',
      topic: data['topic'] as String? ?? '',
      discipline: data['discipline'] as String? ?? '',
      curriculumContext: data['curriculumContext'] as String? ?? '',
      supervisor: data['supervisor'] as String? ?? '',
      researchQuestion: data['researchQuestion'] as String? ?? '',
      aim: data['aim'] as String? ?? '',
      expectedMetric: data['expectedMetric'] as String? ?? '',
      objectives: rawObjectives is List
          ? rawObjectives.whereType<String>().toList(growable: false)
          : const [],
      methodology: data['methodology'] as String? ?? '',
      planningNotes: data['planningNotes'] as String? ?? '',
      protocolNotes: data['protocolNotes'] as String? ?? '',
      supervisorBriefNotes: data['supervisorBriefNotes'] as String? ?? '',
      dataInstrumentNotes: data['dataInstrumentNotes'] as String? ?? '',
      publicStudyCode: data['publicStudyCode'] as String? ?? '',
      updatedAt: updatedAt is Timestamp ? updatedAt.toDate() : null,
    );
  }
}
