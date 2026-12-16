import 'package:material_ui/material_ui.dart';

import 'models/project.dart';
import 'screens/history_screen.dart';
import 'services/app_store.dart';
import 'services/recording_time.dart';
import 'screens/home_screen.dart';
import 'screens/projects_screen.dart';
import 'screens/reading_screen.dart';
import 'screens/vocabulary_screen.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'widgets/bottom_navigation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 오늘 녹음한 시간·누적 시간을 먼저 불러와요.
  await RecordingTime.instance.load();
  // 휴대폰에 저장된 낭독 기록과 단어장을 불러와요.
  await AppStore.instance.load();
  runApp(const ReadSpeakApp());
}

class ReadSpeakApp extends StatelessWidget {
  const ReadSpeakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReadSpeak',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // PC 웹에서 볼 때는 휴대폰 폭(최대 480)으로 가운데에 보여줘요.
      builder: (context, child) => ColoredBox(
        color: AppColors.blob,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: child,
          ),
        ),
      ),
      home: const MainShell(),
    );
  }
}

/// 하단 메뉴로 네 화면을 오가는 틀
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final _readingKey = GlobalKey<ReadingScreenState>();

  void _go(int i) => setState(() => _index = i);

  /// 홈의 "낭독 시작": 낭독 탭으로 가서 제목 창을 바로 띄워요.
  /// [project]가 있으면 그 프로젝트(폴더)에 저장돼요.
  void _startReading([Project? project]) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    _go(1);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _readingKey.currentState?.startFlow(project: project),
    );
  }

  void _openProjects() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProjectsScreen(onRecord: _startReading),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        onStartReading: () => _startReading(),
        onOpenProjects: _openProjects,
        onOpenHistory: () => _go(3),
        onOpenVocabulary: () => _go(2),
      ),
      ReadingScreen(key: _readingKey),
      const VocabularyScreen(),
      const HistoryScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _index,
        onTap: _go,
      ),
    );
  }
}
