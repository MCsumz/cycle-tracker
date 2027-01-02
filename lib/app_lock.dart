import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';
import 'package:pointycastle/export.dart' hide State, Padding;
import 'package:shared_preferences/shared_preferences.dart';

import 'sync/crypto.dart';
import 'ui.dart';
import 'widgets/motion.dart';

/// So viele Ziffern darf eine PIN haben. Niemand muss wählen: Es ist Platz für
/// die längere, und die App merkt selbst, wann die kürzere fertig ist.
/// Die erste gilt für PINs von vor 0.8.7, bei denen die Länge nicht gespeichert
/// ist.
const pinLengths = [4, 6];

enum BiometricKind { fingerprint, faceId, touchId }

/// Fingerabdruck oder Gesicht, in Tests ersetzbar.
abstract class Biometrics {
  /// null, wenn am Handy nichts eingerichtet ist.
  Future<BiometricKind?> available();
  Future<bool> ask(AppLocalizations l);
}

class SystemBiometrics implements Biometrics {
  final _auth = LocalAuthentication();

  @override
  Future<BiometricKind?> available() async {
    try {
      final types = await _auth.getAvailableBiometrics();
      if (types.isEmpty) return null;
      if (!Platform.isIOS) return BiometricKind.fingerprint;
      return types.contains(BiometricType.face)
          ? BiometricKind.faceId
          : BiometricKind.touchId;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> ask(AppLocalizations l) async {
    try {
      return await _auth.authenticate(
        localizedReason: l.lockReason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: 'Cycle Tracker',
            signInHint: '',
            cancelButton: l.usePin,
          ),
          IOSAuthMessages(localizedFallbackTitle: l.usePin),
        ],
      );
    } catch (_) {
      // Abgebrochen, zu viele Versuche, … Die PIN geht immer.
      return false;
    }
  }
}

/// App-Sperre mit eigener PIN, nur für dieses Handy.
class AppLock extends ChangeNotifier {
  AppLock(
    this.prefs, {
    Biometrics? biometrics,
    DateTime Function() now = DateTime.now,
  })  : _biometrics = biometrics ?? SystemBiometrics(),
        _now = now {
    _locked = enabled;
  }

  static const _pinKey = 'app_lock_pin';
  static const _biometricKey = 'app_lock_biometric';
  static const _wrongKey = 'app_lock_wrong';
  static const _waitKey = 'app_lock_wait';

  /// So lange darf man kurz in eine andere App wechseln.
  static const grace = Duration(seconds: 30);

  /// Nach so vielen falschen PINs muss man warten, jedes Mal länger.
  static const freeAttempts = 5;
  static const _maxWait = Duration(minutes: 15);

  final SharedPreferences prefs;
  final Biometrics _biometrics;
  final DateTime Function() _now;
  bool _locked = false;
  bool _asking = false;
  bool _background = false;
  DateTime? _left;

  bool get enabled => prefs.getString(_pinKey) != null;

  /// So viele Ziffern hat die PIN, geprüft wird bei der letzten.
  int get digits {
    final parts = prefs.getString(_pinKey)?.split(':') ?? const [];
    return parts.length > 2 ? int.parse(parts[2]) : pinLengths.first;
  }

  bool get biometric => enabled && (prefs.getBool(_biometricKey) ?? false);
  bool get locked => _locked;

  /// Inhalt verbergen, auch in der Übersicht der offenen Apps.
  bool get covered => _locked || (enabled && _background);

  Future<BiometricKind?> availableBiometric() => _biometrics.available();

  static String _hash(String pin, String salt) =>
      toHex((PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
            ..init(Pbkdf2Parameters(fromHex(salt), 5000, 32)))
          .process(Uint8List.fromList(utf8.encode(pin))));

  Future<void> setPin(String pin) async {
    final rnd = Random.secure();
    final salt = toHex(List.generate(16, (_) => rnd.nextInt(256)));
    await _clearWrong();
    await prefs.setString(_pinKey, '$salt:${_hash(pin, salt)}:${pin.length}');
    notifyListeners();
  }

  Future<void> disable() async {
    await prefs.remove(_pinKey);
    await prefs.remove(_biometricKey);
    await _clearWrong();
    _locked = false;
    notifyListeners();
  }

  /// Einschalten klappt nur, wenn das Handy die Person erkennt.
  Future<bool> setBiometric(bool on, AppLocalizations l) async {
    if (on && !await askBiometric(l)) return false;
    await prefs.setBool(_biometricKey, on);
    notifyListeners();
    return true;
  }

  Future<void> _clearWrong() async {
    await prefs.remove(_wrongKey);
    await prefs.remove(_waitKey);
  }

  /// Bis dahin wird keine PIN geprüft.
  DateTime? get waitUntil {
    final ms = prefs.getInt(_waitKey);
    if (ms == null) return null;
    final until = DateTime.fromMillisecondsSinceEpoch(ms);
    final left = until.difference(_now());
    // Weiter weg nur, wenn jemand die Uhr verstellt hat.
    return left > Duration.zero && left <= _maxWait ? until : null;
  }

  Future<bool> checkPin(String pin) async {
    final stored = prefs.getString(_pinKey)?.split(':');
    if (stored == null || waitUntil != null) return false;
    if (_hash(pin, stored[0]) == stored[1]) {
      await _clearWrong();
      return true;
    }
    final wrong = (prefs.getInt(_wrongKey) ?? 0) + 1;
    await prefs.setInt(_wrongKey, wrong);
    if (wrong >= freeAttempts) {
      final seconds = 30 * (1 << min(wrong - freeAttempts, 5));
      final until =
          _now().add(Duration(seconds: min(seconds, _maxWait.inSeconds)));
      await prefs.setInt(_waitKey, until.millisecondsSinceEpoch);
    }
    return false;
  }

  void unlock() {
    _locked = false;
    _left = null;
    notifyListeners();
  }

  Future<bool> askBiometric(AppLocalizations l) async {
    if (_asking) return false;
    _asking = true;
    var ok = false;
    try {
      ok = await _biometrics.ask(l);
    } finally {
      _asking = false;
      // Die Abfrage selbst schiebt die App auch kurz in den Hintergrund. Das
      // zählt nicht, sonst käme nach jedem Abbruch gleich die nächste.
      if (ok || _locked) _left = null;
      if (_lockIfAway()) notifyListeners();
    }
    return ok;
  }

  /// Sperrt nach längerer Abwesenheit.
  bool _lockIfAway() {
    if (_left == null || _background || _asking) return false;
    final away = _now().difference(_left!);
    // Unter null, wenn inzwischen jemand die Uhr zurückgestellt hat.
    if (enabled && (away >= grace || away.isNegative)) _locked = true;
    _left = null;
    return _locked;
  }

  /// Gibt true zurück, wenn jetzt nach dem Entsperren gefragt werden soll.
  bool onLifecycle(AppLifecycleState state) {
    _background = state != AppLifecycleState.resumed;
    if (state == AppLifecycleState.hidden) _left ??= _now();
    final ask = _lockIfAway();
    if (enabled) notifyListeners();
    return ask;
  }
}

/// Zeigt am Android-Handy ein Vorschaubild in der Übersicht der offenen Apps,
/// aber nur ohne App-Sperre. Am iPhone verdeckt [LockGate] das Bild.
void watchPreview(AppLock lock) {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  bool? shown;
  void update() {
    if (shown == !lock.enabled) return;
    shown = !lock.enabled;
    _preview.invokeMethod<void>('show', shown).ignore();
  }

  lock.addListener(update);
  update();
}

const _preview = MethodChannel('cycle_tracker/preview');

/// Hält am Android-Handy den Bildschirm aus Bildschirmfotos und der Übersicht
/// heraus, solange etwas Geheimes darauf steht. Am iPhone gibt es das nicht.
void secureWindow(bool on) {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  _preview.invokeMethod<void>('secure', on).ignore();
}

/// Liegt über der ganzen App und verdeckt sie, solange sie gesperrt ist.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.lock, required this.child});
  final AppLock lock;
  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    // Beim Zurückgehen wird zuerst gefragt, wer zuerst da war. Das ist die App
    // darum herum, und die würde eine Seite hinter der Sperre schließen.
    final app = context.findAncestorStateOfType<State<WidgetsApp>>();
    if (app case final WidgetsBindingObserver app) {
      binding
        ..removeObserver(app)
        ..addObserver(this)
        ..addObserver(app);
    } else {
      binding.addObserver(this);
    }
    binding.addPostFrameCallback((_) => _biometric());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.lock.onLifecycle(state)) _biometric();
  }

  /// Solange gesperrt ist, führt Zurück nirgends hin.
  @override
  Future<bool> didPopRoute() async => widget.lock.locked;

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) =>
      widget.lock.locked;

  Future<void> _biometric() async {
    final lock = widget.lock;
    if (!mounted || !lock.locked || !lock.biometric) return;
    if (await lock.askBiometric(context.l)) lock.unlock();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.lock,
        builder: (context, _) {
          final lock = widget.lock;
          return Stack(
            fit: StackFit.expand,
            children: [
              ExcludeFocus(
                // Nicht für den kurzen Blick auf eine Benachrichtigung, sonst
                // wäre die Tastatur danach weg.
                excluding: lock.locked,
                // Gesperrt steht alles still, die Startseite baut sich also
                // erst nach dem Entsperren auf.
                child: TickerMode(
                  enabled: !lock.covered,
                  child: Offstage(offstage: lock.covered, child: widget.child),
                ),
              ),
              if (lock.locked)
                Scaffold(
                  body: SafeArea(
                    child: PinPad(
                      title: context.l.pinEnter,
                      digits: lock.digits,
                      onPin: (pin) => _check(context, lock, pin, lock.unlock),
                      onBiometric: lock.biometric ? _biometric : null,
                    ),
                  ),
                )
              else if (lock.covered)
                const Scaffold(
                    body: Center(child: Icon(Icons.lock_outline, size: 56))),
            ],
          );
        },
      );
}

/// Prüft [pin] und gibt sonst den Fehlertext zurück.
Future<String?> _check(BuildContext context, AppLock lock, String pin,
    VoidCallback onRight) async {
  final l = context.l;
  if (await lock.checkPin(pin)) {
    onRight();
    return null;
  }
  final until = lock.waitUntil;
  return until == null
      ? l.pinWrong
      : l.pinWait(l.time(until.add(const Duration(minutes: 1))));
}

/// PIN festlegen oder vor einer Änderung abfragen. Gibt beim Festlegen die
/// neue PIN zurück, beim Abfragen einen leeren Text, bei Abbruch null.
class PinPage extends StatefulWidget {
  const PinPage({super.key, required this.lock, required this.create});
  final AppLock lock;
  final bool create;

  static Future<String?> open(BuildContext context, AppLock lock,
          {required bool create}) =>
      Navigator.push<String>(
          context,
          MaterialPageRoute(
              builder: (_) => PinPage(lock: lock, create: create)));

  @override
  State<PinPage> createState() => _PinPageState();
}

class _PinPageState extends State<PinPage> {
  String? _first;

  void _done(String result) {
    if (mounted) Navigator.pop(context, result);
  }

  Future<String?> _create(String pin) async {
    if (_first == null) {
      setState(() => _first = pin);
      return null;
    }
    if (_first == pin) {
      _done(pin);
      return null;
    }
    setState(() => _first = null);
    return context.l.pinMismatch;
  }

  Future<void> _biometric() async {
    if (await widget.lock.askBiometric(context.l)) _done('');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final lock = widget.lock;
    return Scaffold(
      appBar: AppBar(title: Text(l.lockTitle)),
      body: SafeArea(
        child: widget.create
            ? PinPad(
                title: _first == null ? l.pinNew : l.pinRepeat,
                digits: _first?.length,
                // Die leere Zeile hält die Tasten an ihrem Platz.
                hint: _first == null ? l.pinChangeSub : '',
                note: l.pinForgot,
                onPin: _create,
              )
            : PinPad(
                title: l.pinEnter,
                digits: lock.digits,
                onPin: (pin) => _check(context, lock, pin, () => _done('')),
                onBiometric: lock.biometric ? _biometric : null,
              ),
      ),
    );
  }
}

/// Zifferntasten. Liegt auch über dem Navigator, darf also keine Tooltips
/// verwenden.
class PinPad extends StatefulWidget {
  const PinPad(
      {super.key,
      required this.title,
      required this.digits,
      required this.onPin,
      this.hint,
      this.note,
      this.onBiometric});
  final String title;

  /// So viele hat die PIN, geprüft wird bei der letzten. null für eine neue,
  /// die jede Länge aus [pinLengths] haben darf.
  final int? digits;

  /// Unter dem Titel.
  final String? hint;
  final String? note;

  /// Gibt einen Fehlertext zurück oder null, wenn alles passt.
  final Future<String?> Function(String pin) onPin;
  final VoidCallback? onBiometric;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  /// Immer gleich viele Punkte, damit sie die Länge nicht verraten.
  static final _most = pinLengths.reduce(max);

  var _pin = '';
  String? _error;
  var _errors = 0;
  var _busy = false;

  Future<void> _digit(int n) async {
    if (_busy) return;
    setState(() {
      _pin += '$n';
      _error = null;
    });
    if (_pin.length >= (widget.digits ?? _most)) await _finish();
  }

  /// Eine neue PIN, die hier enden oder weitergehen darf.
  bool get _mayEnd =>
      widget.digits == null &&
      pinLengths.contains(_pin.length) &&
      _pin.length < _most;

  Future<void> _finish() async {
    if (_busy) return;
    _busy = true;
    final error = await widget.onPin(_pin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _pin = '';
      _error = error;
      if (error != null) _errors++;
    });
  }

  Widget _key(Widget child, String label, VoidCallback? onTap,
          {Color? color}) =>
      Padding(
        padding: const EdgeInsets.all(8),
        child: SizedBox.square(
          dimension: 72,
          child: onTap == null
              ? null
              : Semantics(
                  button: true,
                  label: label,
                  excludeSemantics: true,
                  onTap: onTap,
                  child: Material(
                    color: color ??
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(onTap: onTap, child: Center(child: child)),
                  ),
                ),
        ),
      );

  Widget _number(int n) => _key(
      Text('$n', style: Theme.of(context).textTheme.headlineSmall),
      '$n',
      () => _digit(n));

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 40),
            const SizedBox(height: 12),
            Text(widget.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
            if (widget.hint case final hint?) ...[
              const SizedBox(height: 4),
              Text(hint,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ],
            const SizedBox(height: 20),
            Semantics(
              label: '${_pin.length}/$_most',
              child: React(
                  value: _errors,
                  shake: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < _most; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: 16,
                          height: 16,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _pin.length ? scheme.primary : null,
                            border: Border.all(color: scheme.primary, width: 2),
                          ),
                        ),
                    ],
                  )),
            ),
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: Text(_error ?? '',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.error)),
            ),
            const SizedBox(height: 8),
            for (final row in const [0, 3, 6])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 1; i <= 3; i++) _number(row + i),
                ],
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.digits == null)
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, a) => ScaleTransition(
                      scale: a,
                      child: FadeTransition(opacity: a, child: child),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_mayEnd),
                      child: _key(
                        Icon(Icons.check, size: 30, color: scheme.onPrimary),
                        l.pinDone,
                        _mayEnd ? _finish : null,
                        color: scheme.primary,
                      ),
                    ),
                  )
                else
                  _key(
                      Icon(
                          Theme.of(context).platform == TargetPlatform.iOS
                              ? Icons.face
                              : Icons.fingerprint,
                          size: 30),
                      l.lockReason,
                      widget.onBiometric),
                _number(0),
                _key(const Icon(Icons.backspace_outlined), l.delete, () {
                  if (_pin.isEmpty || _busy) return;
                  setState(() => _pin = _pin.substring(0, _pin.length - 1));
                }),
              ],
            ),
            if (widget.note != null) ...[
              const SizedBox(height: 16),
              Text(widget.note!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
