import 'package:flutter/material.dart';

import '../../controller/schedule_controller.dart';
import '../../model/exercise_model.dart';
import '../../service/workout_log_repository.dart';
import '../../service/schedule_repository.dart';

import 'schedule_editor_page.dart';

import '../workout/workout_session_launcher.dart';

const scheduleDays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
ThemeData scheduleTheme() => ThemeData.dark().copyWith(
  scaffoldBackgroundColor: const Color(0xFF1C1C1E),
  colorScheme: const ColorScheme.dark(primary: Color(0xFF00F0FF)),
);

class ScheduleListPage extends StatelessWidget {
  final ScheduleController controller;
  final Future<ExerciseModel?> Function(BuildContext)? pickExercise;
  final WorkoutLogRepository? logRepository;
  const ScheduleListPage({
    super.key,
    required this.controller,
    this.pickExercise,
    this.logRepository,
  });
  @override
  Widget build(BuildContext context) => Theme(
    data: scheduleTheme(),
    child: Scaffold(
      appBar: AppBar(title: const Text('My Workout Schedule')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ScheduleEditorPage(
              controller: controller,
              pickExercise: pickExercise,
            ),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Buat Jadwal'),
      ),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          if (controller.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Jadwal berulang setiap minggu • waktu lokal perangkat',
              ),
              if (controller.reminderWarning.isNotEmpty)
                Text(
                  controller.reminderWarning,
                  style: const TextStyle(color: Colors.amber),
                ),
              if (controller.error.isNotEmpty) ...[
                Text(controller.error),
                TextButton(
                  onPressed: controller.retry,
                  child: const Text('Coba Lagi'),
                ),
              ],
              if (controller.schedules.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Belum ada jadwal. Buat jadwal pertama Anda.'),
                ),
              for (final s in controller.schedules)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          s.weekdays.map((d) => scheduleDays[d - 1]).join(', '),
                        ),
                        Text(
                          s.workoutMinutes == null
                              ? 'Jam belum diatur • edit jadwal'
                              : 'Jam ${TimeOfDay(hour: s.workoutMinutes! ~/ 60, minute: s.workoutMinutes! % 60).format(context)}',
                        ),
                        Text(
                          s.reminderEnabled
                              ? (s.reminderMinutes == 0
                                    ? 'Pengingat aktif • saat latihan dimulai'
                                    : 'Pengingat aktif • ${s.reminderMinutes} menit sebelumnya')
                              : 'Pengingat nonaktif',
                        ),
                        for (final e in s.exercises)
                          Text(
                            '${e.name} • ${e.sets} × ${e.reps}${e.weight == null ? '' : ' • ${e.weight} kg'}',
                          ),
                        ElevatedButton.icon(
                          key: Key('start-workout-${s.id}'),
                          onPressed: () => startWorkoutWithDraftCheck(
                            context: context,
                            schedule: s,
                            pickExercise: pickExercise,
                          ),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Start Workout'),
                        ),
                        IconButton(
                          tooltip: 'Edit jadwal',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: controller.saving
                              ? null
                              : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ScheduleEditorPage(
                                      controller: controller,
                                      existing: s,
                                      pickExercise: pickExercise,
                                    ),
                                  ),
                                ),
                        ),
                        IconButton(
                          tooltip: 'Hapus jadwal',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: controller.saving
                              ? null
                              : () async {
                                  final logs =
                                      logRepository ??
                                      LocalWorkoutLogRepository();
                                  List<Map<String, dynamic>> drafts;
                                  try {
                                    drafts = await logs.getDraftsForSchedule(
                                      s.id,
                                    );
                                  } catch (_) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Gagal memeriksa draft. Jadwal tidak dihapus.',
                                          ),
                                        ),
                                      );
                                    }
                                    return;
                                  }
                                  if (!context.mounted) return;
                                  final choice = await showDialog<String>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Hapus Jadwal'),
                                      content: Text(
                                        drafts.isEmpty
                                            ? 'Yakin ingin menghapus jadwal "${s.name}"?'
                                            : 'Jadwal "${s.name}" memiliki ${drafts.length} draft. Simpan untuk dilanjutkan atau buang draft?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('Batal'),
                                        ),
                                        if (drafts.isNotEmpty)
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, 'keep'),
                                            child: const Text('Simpan Draft'),
                                          ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, 'discard'),
                                          child: Text(
                                            drafts.isEmpty
                                                ? 'Hapus'
                                                : 'Buang Draft & Hapus',
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (choice == null || !context.mounted) {
                                    return;
                                  }
                                  final localAtomic =
                                      controller.repository
                                          is LocalScheduleRepository &&
                                      logRepository == null;
                                  final deleted = await controller.delete(
                                    s.id,
                                    discardDrafts:
                                        choice == 'discard' && localAtomic,
                                  );
                                  if (!deleted ||
                                      choice != 'discard' ||
                                      localAtomic) {
                                    return;
                                  }
                                  // Test/in-memory repositories do not share a SQLite transaction.
                                  try {
                                    for (final draft
                                        in await logs.getDraftsForSchedule(
                                          s.id,
                                        )) {
                                      await logs.discardDraft(
                                        draft['id'] as String,
                                      );
                                    }
                                  } catch (_) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Jadwal dihapus, tetapi draft gagal dibuang. Draft tetap dapat dilanjutkan.',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
