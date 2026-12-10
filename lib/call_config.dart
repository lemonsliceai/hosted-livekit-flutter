import 'characters.dart';
import 'lemonslice/lemonslice.dart';

/// Where your backend lives. It serves the two routes from `server/`.
/// The simulator can reach your Mac on localhost. A real phone needs your Mac's LAN address or a deployed URL:
///
///   flutter run --dart-define=LEMONSLICE_URL=http://192.168.1.20:3001
const _backendUrl = String.fromEnvironment('LEMONSLICE_URL', defaultValue: 'http://localhost:3001');

/// The start-call route for one character. The id rides in the URL so the backend can choose
/// that character's voice and personality. A backend that ignores it gives everyone the same ones.
String startCallUrl(Character character) =>
    '$_backendUrl/api/lemonslice/start-call?character=${Uri.encodeQueryComponent(character.id)}';

/// Video models in menu order. The first is selected by default.
const List<LemonSliceVideoModelOption> models = [
  LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay),
  LemonSliceVideoModelOption(LemonSliceVideoModel.premium),
  LemonSliceVideoModelOption(LemonSliceVideoModel.standard),
];
