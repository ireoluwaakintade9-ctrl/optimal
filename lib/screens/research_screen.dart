import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/research_project.dart';
import 'research_planning_screen.dart';
import 'research_protocol_screen.dart';
import 'research_sources_screen.dart';
import 'supervisor_brief_screen.dart';
import 'data_instrument_screen.dart';
import 'participate_study_screen.dart';
import 'research_collection_screen.dart';
import 'research_results_screen.dart';
import '../services/research_project_service.dart';
import '../services/research_source_service.dart';
import '../theme/optimal_theme.dart';

class ResearchScreen extends StatefulWidget {
  const ResearchScreen({super.key});

  @override
  State<ResearchScreen> createState() => _ResearchScreenState();
}

class _ResearchScreenState extends State<ResearchScreen> {
  late final ResearchProjectService _projectService;

  @override
  void initState() {
    super.initState();
    _projectService = ResearchProjectService();
  }

  Future<void> _createProject() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _ResearchProjectFormScreen(service: _projectService),
      ),
    );
  }

  Future<void> _openProject(ResearchProject project) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _ResearchProjectDetailScreen(
          project: project,
          service: _projectService,
        ),
      ),
    );
  }

  Future<void> _openSources(ResearchProject project) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ResearchSourcesScreen(
          project: project,
          service: ResearchSourceService(),
        ),
      ),
    );
  }

  Future<void> _openPlanner(ResearchProject project) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            ResearchPlanningScreen(project: project, service: _projectService),
      ),
    );
  }

  Future<void> _openProtocol(ResearchProject project) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            ResearchProtocolScreen(project: project, service: _projectService),
      ),
    );
  }

  Future<void> _openSupervisorBrief(ResearchProject project) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            SupervisorBriefScreen(project: project, service: _projectService),
      ),
    );
  }

  Future<void> _openDataInstrument(ResearchProject project) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            DataInstrumentScreen(project: project, service: _projectService),
      ),
    );
  }

  Future<void> _openCollection(ResearchProject project) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ResearchCollectionScreen(project: project),
      ),
    );
  }

  Future<void> _openResults(ResearchProject project) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ResearchResultsScreen(project: project),
      ),
    );
  }

  Future<void> _participate() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ParticipateStudyScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Sign in to use your research workspace.'),
      );
    }

    return StreamBuilder<List<ResearchProject>>(
      stream: _projectService.watchProjects(),
      builder: (context, snapshot) {
        final projects = snapshot.data ?? const <ResearchProject>[];
        final primaryProject = projects.isEmpty ? null : projects.first;

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Research Workspace',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.35,
                          ),
                        ),
                      ),
                      _WorkspaceCount(count: projects.length),
                    ],
                  ),
                  const SizedBox(height: 9),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _participate,
                      icon: const Icon(Icons.how_to_reg_outlined),
                      label: const Text('Participate in a study'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _createProject,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text('New Study / Project'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        backgroundColor: const Color(0xFF6855FF),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ResearchIntegrityBanner(),
                  const SizedBox(height: 18),
                  if (snapshot.hasError)
                    _ResearchErrorCard(message: snapshot.error.toString())
                  else if (snapshot.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (primaryProject == null)
                    _EmptyProjectsCard(onCreate: _createProject)
                  else ...[
                    _FeaturedResearchProjectCard(
                      project: primaryProject,
                      onOpen: () => _openProject(primaryProject),
                      onSources: () => _openSources(primaryProject),
                      onPlan: () => _openPlanner(primaryProject),
                    ),
                    const SizedBox(height: 14),
                    _ProtocolSynthesisPreview(
                      onOpen: () => _openProtocol(primaryProject),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Specialized Research Tools',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          'Your workspace',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    GridView.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.35,
                      children: [
                        _ResearchToolTile(
                          icon: Icons.menu_book_outlined,
                          title: 'Literature & Sources',
                          subtitle: 'Organize study evidence',
                          onTap: () => _openSources(primaryProject),
                        ),
                        _ResearchToolTile(
                          icon: Icons.auto_awesome_outlined,
                          title: 'Research Planner',
                          subtitle: 'Shape your study plan',
                          onTap: () => _openPlanner(primaryProject),
                        ),
                        _ResearchToolTile(
                          icon: Icons.assignment_outlined,
                          title: 'Protocol Synthesis',
                          subtitle: 'Build a review draft',
                          onTap: () => _openProtocol(primaryProject),
                        ),
                        _ResearchToolTile(
                          icon: Icons.poll_outlined,
                          title: 'Data Instrument',
                          subtitle: 'Draft questions and consent',
                          onTap: () => _openDataInstrument(primaryProject),
                        ),
                        _ResearchToolTile(
                          icon: Icons.groups_outlined,
                          title: 'Collect Responses',
                          subtitle: 'Open anonymous collection',
                          onTap: () => _openCollection(primaryProject),
                        ),
                        _ResearchToolTile(
                          icon: Icons.bar_chart_rounded,
                          title: 'Results Analysis',
                          subtitle: 'Review response patterns',
                          onTap: () => _openResults(primaryProject),
                        ),
                        _ResearchToolTile(
                          icon: Icons.supervisor_account_outlined,
                          title: 'Supervisor Brief',
                          subtitle: 'Prepare a review summary',
                          onTap: () => _openSupervisorBrief(primaryProject),
                        ),
                      ],
                    ),
                    if (projects.length > 1) ...[
                      const SizedBox(height: 22),
                      Text(
                        'Additional Studies',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...projects
                          .skip(1)
                          .map(
                            (project) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _ResearchProjectCard(
                                project: project,
                                onTap: () => _openProject(project),
                              ),
                            ),
                          ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WorkspaceCount extends StatelessWidget {
  const _WorkspaceCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF715CFF).withValues(alpha: .18),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        '$count active',
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}

class _ResearchIntegrityBanner extends StatelessWidget {
  const _ResearchIntegrityBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF211C39),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, color: Color(0xFF4EE3DB)),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ACADEMIC INTEGRITY ADVISORY',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF91E5E1),
                    fontWeight: FontWeight.w800,
                    letterSpacing: .55,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'AI suggestions support your thinking. Verify sources and review research decisions with your supervisor before submission.',
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedResearchProjectCard extends StatelessWidget {
  const _FeaturedResearchProjectCard({
    required this.project,
    required this.onOpen,
    required this.onSources,
    required this.onPlan,
  });

  final ResearchProject project;
  final VoidCallback onOpen;
  final VoidCallback onSources;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final question = project.researchQuestion.isNotEmpty
        ? project.researchQuestion
        : project.aim;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF19162C),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFF4A3D79)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.circle, size: 8, color: Color(0xFF20D5E4)),
              const SizedBox(width: 7),
              Text(
                'PRIMARY STUDY',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF7BE9F1),
                  fontWeight: FontWeight.w800,
                  letterSpacing: .6,
                ),
              ),
              const Spacer(),
              _StatusPill(
                label: project.discipline.isEmpty
                    ? 'Research'
                    : project.discipline,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            project.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            project.supervisor.isEmpty
                ? 'Supervisor: Not added yet'
                : 'Supervisor: ${project.supervisor}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 13),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RESEARCH QUESTION / AIM',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFFC5B7FF),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  question.isEmpty ? project.topic : question,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '5-stage research journey',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text('Stage 1 of 5', style: theme.textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: const LinearProgressIndicator(
              value: .2,
              minHeight: 6,
              color: Color(0xFF22D3E6),
              backgroundColor: Color(0xFF35314A),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Next: Review literature and organize sources',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 13),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.science_outlined),
              label: const Text('Enter Research Studio'),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 5,
            children: [
              TextButton.icon(
                onPressed: onSources,
                icon: const Icon(Icons.menu_book_outlined, size: 17),
                label: const Text('Sources'),
              ),
              TextButton.icon(
                onPressed: onPlan,
                icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                label: const Text('Research plan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 125),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelSmall,
    ),
  );
}

class _ProtocolSynthesisPreview extends StatelessWidget {
  const _ProtocolSynthesisPreview({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1932),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: Colors.white.withValues(alpha: .08)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFFB9A7FF)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Protocol Synthesis',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const _StatusPill(label: 'Ready'),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Turn your study brief and saved findings into an editable protocol draft for supervisor review.',
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResearchToolTile extends StatelessWidget {
  const _ResearchToolTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: const Color(0xFF1A172D),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withValues(alpha: .07)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: const Color(0xFF66DDE9), size: 20),
              const Spacer(),
              Text(
                title,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResearchWelcomeCard extends StatelessWidget {
  const _ResearchWelcomeCard({
    required this.projectCount,
    required this.onCreate,
  });

  final int projectCount;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF30236B), Color(0xFF211C4A), Color(0xFF10354B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
        boxShadow: [
          BoxShadow(
            color: OptimalColors.accent.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: OptimalColors.logoGradient,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.science_outlined,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 11),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'RESEARCH STUDIO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .8,
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                Icons.auto_awesome,
                color: Colors.white.withValues(alpha: .7),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Turn your idea\ninto a clear study.',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -.55,
              height: 1.12,
              fontSize: 27,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Shape your question, plan your method, and keep each project moving forward.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: .78),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          const _ResearchJourneyStrip(),
          const SizedBox(height: 20),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              FilledButton.tonalIcon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create research project'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: OptimalColors.accent,
                ),
              ),
              Text(
                '$projectCount ${projectCount == 1 ? 'project' : 'projects'} saved',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .86),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResearchJourneyStrip extends StatelessWidget {
  const _ResearchJourneyStrip();

  @override
  Widget build(BuildContext context) {
    const steps = ['Define', 'Review', 'Plan', 'Collect', 'Write'];
    return Row(
      children: [
        for (var index = 0; index < steps.length; index++) ...[
          if (index > 0)
            Expanded(
              child: Container(
                height: 1,
                color: Colors.white.withValues(alpha: .22),
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 27,
                height: 27,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .12),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                steps[index],
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .84),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _EmptyProjectsCard extends StatelessWidget {
  const _EmptyProjectsCard({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(
              Icons.folder_open_outlined,
              size: 38,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 10),
            Text(
              'Start your first project',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Save your topic and research direction here. You can return to it later.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create a project'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResearchErrorCard extends StatelessWidget {
  const _ResearchErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Text('Could not load your projects: $message'),
    ),
  );
}

class _ResearchProjectCard extends StatelessWidget {
  const _ResearchProjectCard({required this.project, required this.onTap});

  final ResearchProject project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: OptimalColors.logoGradient,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(Icons.article_outlined, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      project.topic,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.72,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(
                              alpha: .11,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Planning',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Updated ${_formatDate(project.updatedAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResearchRoadmapCard extends StatelessWidget {
  const _ResearchRoadmapCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.status,
  });

  final IconData icon;
  final String title;
  final String description;
  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: Icon(icon, color: theme.colorScheme.secondary),
        title: Text(title),
        subtitle: Text(description),
        trailing: Text(status, style: theme.textTheme.bodySmall),
      ),
    );
  }
}

class _ResearchProjectDetailScreen extends StatefulWidget {
  const _ResearchProjectDetailScreen({
    required this.project,
    required this.service,
  });

  final ResearchProject project;
  final ResearchProjectService service;

  @override
  State<_ResearchProjectDetailScreen> createState() =>
      _ResearchProjectDetailScreenState();
}

class _ResearchProjectDetailScreenState
    extends State<_ResearchProjectDetailScreen> {
  late ResearchProject _project;

  @override
  void initState() {
    super.initState();
    _project = widget.project;
  }

  Future<void> _refreshProject() async {
    final updated = await widget.service.getProject(_project.id);
    if (mounted && updated != null) setState(() => _project = updated);
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _ResearchProjectFormScreen(
          service: widget.service,
          project: _project,
        ),
      ),
    );
    if (saved == true) await _refreshProject();
  }

  Future<void> _openPlanner() async {
    final savedNotes = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) =>
            ResearchPlanningScreen(project: _project, service: widget.service),
      ),
    );
    if (savedNotes != null) await _refreshProject();
  }

  Future<void> _openSources() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ResearchSourcesScreen(
          project: _project,
          service: ResearchSourceService(),
        ),
      ),
    );
  }

  Future<void> _delete() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this research project?'),
        content: const Text(
          'This permanently removes the project brief and its saved sources.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep project'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    try {
      await widget.service.deleteProject(_project.id);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete the project: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final studyText = '${_project.topic} ${_project.researchQuestion}'
        .toLowerCase();
    final curriculumText = _project.curriculumContext.toLowerCase();
    final hasContextMismatch =
        (studyText.contains('undergraduate') ||
            studyText.contains('university')) &&
        (curriculumText.contains('secondary') ||
            curriculumText.contains('primary'));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Research project'),
        actions: [
          IconButton(
            tooltip: 'Delete project',
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF211B45), Color(0xFF102D43)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: const Color(0xFF5A47A2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.circle, size: 8, color: Color(0xFF22D8E8)),
                    const SizedBox(width: 7),
                    Text(
                      'PRIMARY STUDY',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF80E6ED),
                        fontWeight: FontWeight.w800,
                        letterSpacing: .7,
                      ),
                    ),
                    const Spacer(),
                    const _StatusPill(label: 'Research brief'),
                  ],
                ),
                const SizedBox(height: 13),
                Text(
                  _project.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.16,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  _project.topic,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    if (_project.discipline.isNotEmpty)
                      _StatusPill(label: _project.discipline),
                    _StatusPill(
                      label: _project.supervisor.isEmpty
                          ? 'Supervisor not added'
                          : 'Supervisor: ${_project.supervisor}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (hasContextMismatch) ...[
            const SizedBox(height: 10),
            const _ResearchContextNotice(
              message: 'The topic describes undergraduate university students, but the curriculum context says primary or secondary school. Edit the brief and align this field with your university study.',
            ),
          ],
          const SizedBox(height: 11),
          if (_project.curriculumContext.isNotEmpty)
            _BriefSection(
              title: 'Curriculum context',
              body: _project.curriculumContext,
            ),
          _BriefSection(
            title: 'Core research question',
            body: _project.researchQuestion,
          ),
          _BriefSection(title: 'Target aim', body: _project.aim),
          if (_project.expectedMetric.isNotEmpty)
            _BriefSection(
              title: 'Expected outcome or measure',
              body: _project.expectedMetric,
            ),
          if (_project.methodology.isNotEmpty)
            _BriefSection(title: 'Study approach', body: _project.methodology),
          if (_project.objectives.isNotEmpty)
            _BriefSection(
              title: 'Objectives',
              body: _project.objectives.map((item) => '•  $item').join('\n'),
            ),
          if (_project.planningNotes.isNotEmpty)
            _BriefSection(
              title: 'Reviewed planning draft',
              body: _project.planningNotes,
            ),
          const SizedBox(height: 10),
          _ResearchJourneyPanel(),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openSources,
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Sources'),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _openPlanner,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Research plan'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit project brief'),
          ),
        ],
      ),
    );
  }
}

class _ResearchContextNotice extends StatelessWidget {
  const _ResearchContextNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF49371C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE7B65A).withValues(alpha: .5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: Color(0xFFFFD27B)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResearchJourneyPanel extends StatelessWidget {
  const _ResearchJourneyPanel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const milestones = ['Scope', 'Literature', 'Plan', 'Collect', 'Synthesize'];
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF19162C),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '5-Stage Research Journey',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text('Stage 1 of 5', style: theme.textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: const LinearProgressIndicator(
              value: .2,
              minHeight: 6,
              color: Color(0xFF23D3E7),
              backgroundColor: Color(0xFF37324E),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < milestones.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: i == 0
                        ? const Color(0xFF32245C)
                        : Colors.white.withValues(alpha: .045),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: i == 0
                          ? const Color(0xFF8066FF)
                          : Colors.white.withValues(alpha: .06),
                    ),
                  ),
                  child: Text(
                    '${i + 1}. ${milestones[i]}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: i == 0
                          ? const Color(0xFFD6CBFF)
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Next: review literature and organize sources.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _BriefSection extends StatelessWidget {
  const _BriefSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(
              body.isEmpty ? 'Not added yet' : body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: body.isEmpty
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.55)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JourneyStep extends StatelessWidget {
  const _JourneyStep({
    required this.number,
    required this.title,
    this.current = false,
  });

  final String number;
  final String title;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = current
        ? theme.colorScheme.primary
        : theme.colorScheme.outline;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: color.withValues(alpha: 0.14),
            child: Text(number, style: TextStyle(fontSize: 12, color: color)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title)),
          if (current) Chip(label: const Text('Current')),
        ],
      ),
    );
  }
}

const _methodOptions = [
  'Not decided yet',
  'Qualitative',
  'Quantitative',
  'Mixed methods',
  'Experimental',
  'Literature review',
];

class _ResearchProjectFormScreen extends StatefulWidget {
  const _ResearchProjectFormScreen({required this.service, this.project});

  final ResearchProjectService service;
  final ResearchProject? project;

  @override
  State<_ResearchProjectFormScreen> createState() =>
      _ResearchProjectFormScreenState();
}

class _ResearchProjectFormScreenState
    extends State<_ResearchProjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _topicController;
  late final TextEditingController _disciplineController;
  late final TextEditingController _curriculumContextController;
  late final TextEditingController _supervisorController;
  late final TextEditingController _questionController;
  late final TextEditingController _aimController;
  late final TextEditingController _expectedMetricController;
  late final TextEditingController _objectivesController;
  String _methodology = 'Not decided yet';
  bool _saving = false;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    final project = widget.project;
    _titleController = TextEditingController(text: project?.title ?? '');
    _topicController = TextEditingController(text: project?.topic ?? '');
    _disciplineController = TextEditingController(
      text: project?.discipline ?? '',
    );
    _curriculumContextController = TextEditingController(
      text: project?.curriculumContext ?? '',
    );
    _supervisorController = TextEditingController(
      text: project?.supervisor ?? '',
    );
    _questionController = TextEditingController(
      text: project?.researchQuestion ?? '',
    );
    _aimController = TextEditingController(text: project?.aim ?? '');
    _expectedMetricController = TextEditingController(
      text: project?.expectedMetric ?? '',
    );
    if (project != null && _methodOptions.contains(project.methodology)) {
      _methodology = project.methodology;
    }
    _objectivesController = TextEditingController(
      text: project?.objectives.join('\n') ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _topicController.dispose();
    _disciplineController.dispose();
    _curriculumContextController.dispose();
    _supervisorController.dispose();
    _questionController.dispose();
    _aimController.dispose();
    _expectedMetricController.dispose();
    _objectivesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final objectives = _objectivesController.text
        .split('\n')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .take(12)
        .toList(growable: false);

    try {
      final values = {
        'title': _titleController.text,
        'topic': _topicController.text,
        'discipline': _disciplineController.text,
        'curriculumContext': _curriculumContextController.text,
        'supervisor': _supervisorController.text,
        'researchQuestion': _questionController.text,
        'aim': _aimController.text,
        'expectedMetric': _expectedMetricController.text,
        'objectives': objectives,
        'methodology': _methodology,
      };
      if (widget.project == null) {
        await widget.service.createProject(
          title: values['title'] as String,
          topic: values['topic'] as String,
          discipline: values['discipline'] as String,
          curriculumContext: values['curriculumContext'] as String,
          supervisor: values['supervisor'] as String,
          researchQuestion: values['researchQuestion'] as String,
          aim: values['aim'] as String,
          expectedMetric: values['expectedMetric'] as String,
          objectives: objectives,
          methodology: values['methodology'] as String,
        );
      } else {
        await widget.service.updateProject(
          id: widget.project!.id,
          title: values['title'] as String,
          topic: values['topic'] as String,
          discipline: values['discipline'] as String,
          curriculumContext: values['curriculumContext'] as String,
          supervisor: values['supervisor'] as String,
          researchQuestion: values['researchQuestion'] as String,
          aim: values['aim'] as String,
          expectedMetric: values['expectedMetric'] as String,
          objectives: objectives,
          methodology: values['methodology'] as String,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save this project: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _continueToNextStep() {
    if (_step == 0 && !_formKey.currentState!.validate()) return;
    setState(() => _step++);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.project != null;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit Research Project' : 'New Research Project'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _ResearchSetupHeader(editing: editing, step: _step),
            const SizedBox(height: 14),
            _ResearchSetupStepper(currentStep: _step),
            const SizedBox(height: 14),
            if (_step == 0)
              _ResearchSetupSection(
                number: '1',
                title: 'Scope & affiliation',
                status: 'START HERE',
                children: [
                  TextFormField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Project title',
                      hintText: 'e.g. AI tools and study habits',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a name for this project.'
                        : value.trim().length > 120
                        ? 'Keep the project name under 120 characters.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _topicController,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Research topic',
                      hintText: 'What do you want to study?',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter your topic, even if it is still a rough idea.'
                        : value.trim().length > 2000
                        ? 'Keep the topic under 2,000 characters.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _disciplineController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Subject & department',
                      hintText: 'e.g. Education · Educational Technology',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _curriculumContextController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Curriculum context',
                      hintText: 'e.g. Senior secondary mathematics curriculum',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _supervisorController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Supervisor / principal investigator',
                      hintText: 'Optional',
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ResearchSetupHint(
                    icon: Icons.verified_user_outlined,
                    title: 'Academic integrity',
                    message: 'AI suggestions are a starting point. Review your work with your supervisor before submitting it.',
                  ),
                ],
              ),
            if (_step == 1)
              _ResearchSetupSection(
                number: '2',
                title: 'Question & study aim',
                status: 'OPTIONAL AT FIRST',
                children: [
                  TextFormField(
                    controller: _questionController,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Core research question',
                      hintText: 'What do you want the study to find out?',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _aimController,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Aim & expected outcome',
                      hintText: 'What is the purpose of the study?',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _expectedMetricController,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Expected outcome or measure',
                      hintText: 'What change or evidence will you look for?',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _objectivesController,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Objectives',
                      hintText: 'Write one objective per line.',
                      alignLabelWithHint: true,
                      helperText: 'Up to 12 objectives, one on each line.',
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ResearchSetupHint(
                    icon: Icons.auto_awesome_outlined,
                    title: 'Hypotheses and AI guidance',
                    message: 'After saving your brief, use the Research Planner to develop and review a draft. Confirm it with your supervisor.',
                  ),
                ],
              ),
            if (_step == 2)
              _ResearchSetupSection(
                number: '3',
                title: 'Methodology & roadmap',
                status: 'NEXT STAGE',
                children: [
                  DropdownButtonFormField<String>(
                    value: _methodology,
                    decoration: const InputDecoration(
                      labelText: 'Study approach',
                    ),
                    items: _methodOptions
                        .map(
                          (option) => DropdownMenuItem(
                            value: option,
                            child: Text(option),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) setState(() => _methodology = value);
                    },
                  ),
                  const SizedBox(height: 14),
                  const _ResearchRoadmapRow(
                    icon: Icons.menu_book_outlined,
                    title: 'Find and review sources',
                    detail:
                        'Save citations in your project after it is created.',
                  ),
                  SizedBox(height: 9),
                  const _ResearchRoadmapRow(
                    icon: Icons.route_outlined,
                    title: 'Build your study step by step',
                    detail:
                        'You can update this plan as your research develops.',
                  ),
                  const SizedBox(height: 12),
                  const _ResearchSetupHint(
                    icon: Icons.info_outline_rounded,
                    title: 'Sources and roadmap',
                    message: 'After saving this project, open it to add literature sources and build a research plan.',
                  ),
                ],
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                if (_step > 0)
                  OutlinedButton.icon(
                    onPressed: _saving ? null : () => setState(() => _step--),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Back'),
                  ),
                const Spacer(),
                if (_step < 2)
                  FilledButton.icon(
                    onPressed: _continueToNextStep,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Continue'),
                  )
                else
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _saving
                          ? 'Saving…'
                          : editing
                          ? 'Save changes'
                          : 'Initialize project',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'You can edit this project brief at any time.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResearchSetupHeader extends StatelessWidget {
  const _ResearchSetupHeader({required this.editing, required this.step});

  final bool editing;
  final int step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF211C4A), Color(0xFF182C48)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.primary.withValues(alpha: .24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            editing
                ? 'Update your study setup'
                : 'Build a clear starting point',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Add what you know now. You can refine your question and plan later.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurface.withValues(alpha: .74),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.circle, size: 8, color: colors.secondary),
              const SizedBox(width: 7),
              Text(
                'STEP ${step + 1} OF 3 · ${_stepNames[step]}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.secondary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .55,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

const _stepNames = [
  'PROJECT SCOPE',
  'QUESTION & HYPOTHESES',
  'METHODOLOGY & ROADMAP',
];

class _ResearchSetupStepper extends StatelessWidget {
  const _ResearchSetupStepper({required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const labels = ['Scope', 'Question', 'Method'];
    return Row(
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          if (index > 0)
            Expanded(
              child: Container(
                height: 2,
                color: index <= currentStep
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: index <= currentStep
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHighest,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: index <= currentStep
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(labels[index], style: theme.textTheme.labelSmall),
            ],
          ),
        ],
      ],
    );
  }
}

class _ResearchSetupSection extends StatelessWidget {
  const _ResearchSetupSection({
    required this.number,
    required this.title,
    required this.status,
    required this.children,
  });

  final String number;
  final String title;
  final String status;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: colors.primary.withValues(alpha: .16),
                  child: Text(
                    number,
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  status,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.secondary,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .35,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _ResearchSetupHint extends StatelessWidget {
  const _ResearchSetupHint({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primary.withValues(alpha: .14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.secondary, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResearchRoadmapRow extends StatelessWidget {
  const _ResearchRoadmapRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.secondary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.labelLarge),
              const SizedBox(height: 2),
              Text(
                detail,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _formatDate(DateTime? value) {
  if (value == null) return 'just now';
  final local = value.toLocal();
  return '${local.day}/${local.month}/${local.year}';
}
