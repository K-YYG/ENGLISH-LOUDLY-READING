import 'tts_engine.dart';
import 'tts_engine_native.dart'
    if (dart.library.js_interop) 'tts_engine_web.dart';

export 'tts_engine.dart';

/// 앱 어디서나 같은 원어민 음성 엔진을 써요.
final TtsEngine tts = createTtsEngine();
