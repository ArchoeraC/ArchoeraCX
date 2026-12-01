import 'package:archoera_cx/app/app.dart';
import 'package:archoera_cx/services/core/downloads/task_update.dart';
import 'package:archoera_cx/stores/providers.dart';
import 'package:archoera_cx/stores/tasks.dart';
import 'package:archoera_cx/theme/icons/app_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedTasks extends TaskCenterNotifier {
  _FixedTasks(this.initial);

  final List<TaskUpdate> initial;

  @override
  List<TaskUpdate> build() => initial;

  @override
  int get activeCount => state.where((task) => !task.isTerminal).length;

  @override
  void clearCompleted() {
    state = List.unmodifiable(state.where((task) => !task.isTerminal));
  }
}

void main() {
  group('task tracking', () {
    test('only long-running module methods are tracked', () {
      for (final method in [
        'download.execute',
        'version.plan',
        'version.commit',
        'loader.plan',
        'loader.commit',
        'loader.repair',
        'loader.autoRepair',
        'modpack.inspect',
        'modpack.install',
        'modpack.installLocal',
        'launch.prepare',
        'launch.start',
      ]) {
        expect(isTrackedTaskMethod(method), isTrue, reason: method);
      }

      for (final method in [
        'settings.get',
        'settings.set',
        'instance.list',
        'instance.sync',
        'account.list',
        'resource.search',
        'resource.versions',
        'system.memory',
        'java.scan',
        'launch.logs',
        'launch.log.read',
        'launch.log.tail',
      ]) {
        expect(isTrackedTaskMethod(method), isFalse, reason: method);
      }
    });

    test('terminal updates keep the last known progress', () {
      const running = TaskUpdate(
        taskId: 7,
        method: 'download.execute',
        state: TaskUpdateState.running,
        label: 'Sodium',
        done: 1200,
        total: 4000,
        bytesPerSecond: 900,
        message: 'assets/objects/ab/abcdef',
      );
      const completed = TaskUpdate(
        taskId: 7,
        method: 'download.execute',
        state: TaskUpdateState.completed,
      );

      final merged = completed.carryOver(running);

      expect(merged.state, TaskUpdateState.completed);
      expect(merged.label, 'Sodium');
      expect(merged.done, 1200);
      expect(merged.total, 4000);
      expect(merged.bytesPerSecond, 0);
      expect(merged.message, 'assets/objects/ab/abcdef');
      expect(merged.progress, closeTo(0.3, 0.0001));
    });
  });

  testWidgets('sidebar lists the specific target of each task', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          coreClientProvider.overrideWithValue(null),
          taskCenterProvider.overrideWith(
            () => _FixedTasks(const [
              TaskUpdate(
                taskId: 1,
                method: 'modpack.install',
                state: TaskUpdateState.running,
                label: 'AutumnTown',
                done: 2048,
                total: 4096,
                bytesPerSecond: 1024,
                message: 'mods/create-1.21.1.jar',
              ),
              TaskUpdate(
                taskId: 2,
                method: 'download.execute',
                state: TaskUpdateState.completed,
                label: 'Sodium',
                done: 1048576,
                total: 1048576,
              ),
              TaskUpdate(
                taskId: 3,
                method: 'version.plan',
                state: TaskUpdateState.running,
                label: '1.21.4',
              ),
            ]),
          ),
        ],
        child: const ArchoeraApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(AppIcons.running));
    // The planning row has no byte total, so its progress bar is
    // indeterminate and never settles; advance past the slide transition
    // instead of waiting for every animation to stop.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Modpack · AutumnTown'), findsOneWidget);
    expect(find.text('2 KB / 4 KB'), findsOneWidget);
    expect(find.text('mods/create-1.21.1.jar'), findsOneWidget);
    expect(find.text('Download · Sodium'), findsOneWidget);
    expect(find.text('1.0 MB'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    // Planning is metadata-only: it must not read as a frozen 0/0 transfer.
    expect(find.text('Preparing game files · 1.21.4'), findsOneWidget);
    expect(find.text('Reading version information…'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
