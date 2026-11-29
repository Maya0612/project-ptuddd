import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../models/personal_topic_model.dart';
import '../services/personal_topic_service.dart';
import '../services/planning_service.dart';
import 'plan_list_screen.dart';

class PlanningTabScreen extends StatefulWidget {
  const PlanningTabScreen({
    super.key,
    this.client,
    this.topicService,
    this.planningService,
  });

  final SupabaseClient? client;
  final PersonalTopicService? topicService;
  final PlanningService? planningService;

  @override
  State<PlanningTabScreen> createState() => _PlanningTabScreenState();
}

class _PlanningTabScreenState extends State<PlanningTabScreen> {
  late final PersonalTopicService _topicService =
      widget.topicService ??
      PersonalTopicService(client: widget.client ?? supabase);
  List<PersonalTopic> _topics = [];
  String? _selectedTopicId;
  Object? _loadError;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  Future<void> _loadTopics() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final topics = (await _topicService.fetchApprovedPersonalTopics())
          .where((topic) => topic.id != null)
          .toList();
      if (!mounted) return;

      setState(() {
        _topics = topics;
        if (!topics.any((topic) => topic.id == _selectedTopicId)) {
          _selectedTopicId = topics.isEmpty ? null : topics.first.id;
        }
      });
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Không thể tải đề tài cá nhân.'),
              const SizedBox(height: 8),
              Text('Chi tiết: $_loadError', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadTopics,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (_topics.isEmpty) {
      return Scaffold(
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.pending_actions_rounded, size: 44),
                SizedBox(height: 12),
                Text(
                  'Bạn cần có đề tài đã được duyệt trước khi lập kế hoạch.',
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  'Hãy chờ đề tài cá nhân được duyệt rồi thử lại.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: null,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Tạo kế hoạch'),
        ),
      );
    }

    return Column(
      children: [
        if (_topics.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedTopicId,
              decoration: const InputDecoration(
                labelText: 'Đề tài cá nhân',
                border: OutlineInputBorder(),
              ),
              items: _topics
                  .map(
                    (topic) => DropdownMenuItem<String>(
                      value: topic.id!,
                      child: Text(topic.title),
                    ),
                  )
                  .toList(),
              onChanged: (topicId) {
                if (topicId != null) {
                  setState(() => _selectedTopicId = topicId);
                }
              },
            ),
          ),
        Expanded(
          child: PlanListScreen(
            personalTopicId: _selectedTopicId!,
            service: widget.planningService,
          ),
        ),
      ],
    );
  }
}
