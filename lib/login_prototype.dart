import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/login_intro.dart';

const _ink = Color(0xFF111317);
const _paper = Color(0xFFF5F5F7);
const _muted = Color(0xFF686C73);
const _line = Color(0xFFD9D9DC);
const _assets = 'assets/login_prototype';
const _loginFont = 'Login Manrope';

const _buttonText = TextStyle(
  fontFamily: _loginFont,
  fontSize: 15,
  fontWeight: FontWeight.w600,
  fontVariations: [FontVariation.weight(600)],
  height: 1.35,
);
const _captionText = TextStyle(
  color: _muted,
  fontSize: 12,
  fontWeight: FontWeight.w400,
  height: 1.35,
  letterSpacing: -.08,
);

void main() => runApp(
  ProviderScope(
    child: DevicePreview(
      enabled: kDebugMode,
      builder: (context) => MaterialApp(
        title: 'WE CAN Login',
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        builder: DevicePreview.appBuilder,
        theme: ThemeData(
          fontFamily: _loginFont,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF123671)),
        ),
        home: const LoginIntro(child: _LoginPage()),
      ),
    ),
  ),
);

class _LoginPage extends StatelessWidget {
  const _LoginPage();

  void _previewProvider(BuildContext context, String provider) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('$provider sign-in is a preview.')),
      );
  }

  void _previewLegal(BuildContext context, String title) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: const Text('This link is a placeholder in the prototype.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: _paper,
      body: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 12),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (availableHeight - 12).clamp(0.0, 890.0),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _CloudHeader(availableHeight: availableHeight),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 2),
                        ColorFiltered(
                          // Make the pale JPEG background transparent while keeping
                          // the original colors of the dark logo.
                          colorFilter: const ColorFilter.matrix([
                            1,
                            0,
                            0,
                            0,
                            0,
                            0,
                            1,
                            0,
                            0,
                            0,
                            0,
                            0,
                            1,
                            0,
                            0,
                            -2.392,
                            -4.696,
                            -.912,
                            0,
                            1936,
                          ]),
                          child: Image.asset(
                            '$_assets/logo.jpg',
                            height: 48,
                            excludeFromSemantics: true,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'WE CAN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: _loginFont,
                            fontSize: 31,
                            fontWeight: FontWeight.w600,
                            fontVariations: [FontVariation.weight(750)],
                            letterSpacing: .5,
                            height: 1.15,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Chat. Connect. Belong.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            height: 1.50,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 36),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: _ink,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 48),
                                  textStyle: _buttonText,
                                ),
                                onPressed: () =>
                                    _previewProvider(context, 'Apple'),
                                icon: const Icon(Icons.apple, size: 22),
                                label: const Text('Continue with Apple'),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                style: _outline,
                                onPressed: () =>
                                    _previewProvider(context, 'Google'),
                                icon: const CustomPaint(
                                  size: Size.square(20),
                                  painter: _GoogleMark(),
                                ),
                                label: const Text('Continue with Google'),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                style: _outline,
                                onPressed: () => showModalBottomSheet<void>(
                                  context: context,
                                  isScrollControlled: true,
                                  useSafeArea: true,
                                  showDragHandle: true,
                                  backgroundColor: _paper,
                                  builder: (context) => const _EmailForm(),
                                ),
                                icon: const Icon(Icons.mail_outline, size: 19),
                                label: const Text('Continue with Email'),
                              ),
                              const SizedBox(height: 10),
                              const Row(
                                children: [
                                  Expanded(child: Divider(color: _line)),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: Text(
                                      'or continue with',
                                      style: _captionText,
                                    ),
                                  ),
                                  Expanded(child: Divider(color: _line)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton.filledTonal(
                                    tooltip: 'Continue with phone',
                                    style: _alternate,
                                    onPressed: () =>
                                        _previewProvider(context, 'Phone'),
                                    icon: const Icon(
                                      Icons.phone_outlined,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  IconButton.filledTonal(
                                    tooltip: 'Continue with Discord',
                                    style: _alternate,
                                    onPressed: () =>
                                        _previewProvider(context, 'Discord'),
                                    icon: const Icon(Icons.discord, size: 20),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'By continuing, you agree to our',
                                textAlign: TextAlign.center,
                                style: _captionText,
                              ),
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  TextButton(
                                    style: _legal,
                                    onPressed: () => _previewLegal(
                                      context,
                                      'Terms of Service',
                                    ),
                                    child: const Text('Terms of Service'),
                                  ),
                                  const Text(' and ', style: _captionText),
                                  TextButton(
                                    style: _legal,
                                    onPressed: () => _previewLegal(
                                      context,
                                      'Privacy Policy',
                                    ),
                                    child: const Text('Privacy Policy.'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static final _outline = OutlinedButton.styleFrom(
    foregroundColor: _ink,
    minimumSize: const Size(0, 48),
    textStyle: _buttonText,
    side: const BorderSide(color: _line),
  );

  static final _alternate = IconButton.styleFrom(
    backgroundColor: const Color(0xFFE9E8EC),
    foregroundColor: _ink,
    minimumSize: const Size.square(44),
  );

  static final _legal = TextButton.styleFrom(
    foregroundColor: const Color(0xFF10274A),
    minimumSize: const Size(44, 24),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    padding: const EdgeInsets.symmetric(horizontal: 4),
    textStyle: const TextStyle(
      fontFamily: _loginFont,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      height: 1.35,
      letterSpacing: -.08,
    ),
  );
}

class _GoogleMark extends CustomPainter {
  const _GoogleMark();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final bounds = Rect.fromCircle(center: center, radius: size.width * .39);
    final brush = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .2;
    for (final (start, sweep, color) in const [
      (0.0, .76, Color(0xFF4285F4)),
      (.76, 1.53, Color(0xFF34A853)),
      (2.29, 1.65, Color(0xFFFBBC05)),
      (3.94, 1.72, Color(0xFFEA4335)),
    ]) {
      canvas.drawArc(bounds, start, sweep, false, brush..color = color);
    }
    canvas.drawLine(
      center,
      center + Offset(size.width * .49, 0),
      brush..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleMark oldDelegate) => false;
}

class _CloudHeader extends StatelessWidget {
  const _CloudHeader({required this.availableHeight});

  final double availableHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth.clamp(0.0, 420.0);
      final scale = width / 576;
      const mascotSize = 460.0;
      final safeTop = MediaQuery.paddingOf(context).top;
      // Reserve room for the sign-in options and legal links on tall phones.
      // The outer scroll view handles compact screens and larger text sizes.
      final spareHeight = availableHeight - 437 - 453 * scale;
      final inset = spareHeight
          .clamp(60 * scale, 147 * scale)
          .clamp(safeTop, double.infinity);

      // Extend the cloud into the gap above the logo without moving the form.
      final drop = 40 * scale;
      final still = MediaQuery.disableAnimationsOf(context);
      Widget layer(String file) => Positioned(
        left: (constraints.maxWidth - width) / 2 + 50 * scale,
        top: inset + drop - 5 * scale,
        width: mascotSize * scale,
        height: mascotSize * scale,
        child: Image.asset(
          'assets/mascot/$file',
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      );

      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SizedBox(
          height: inset + 453 * scale,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                bottom: -drop,
                child: const CustomPaint(painter: _NightSky()),
              ),
              if (still) layer('login_head.webp'),
              Positioned.fill(
                bottom: -drop,
                child: const CustomPaint(painter: _CloudEdge()),
              ),
              // The animated frames include the cloud cutout and both paws.
              layer(still ? 'login_paws.webp' : 'login_peek.webp'),
            ],
          ),
        ),
      );
    },
  );
}

// Both painters use a 576-wide design area with room to extend on tablets.
abstract class _HeaderPainter extends CustomPainter {
  const _HeaderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width.clamp(0.0, 420.0) / 576;
    if (scale == 0) return;
    final extra = (size.width / scale - 576) / 2;
    canvas.save();
    canvas.translate(extra * scale, size.height - 453 * scale);
    canvas.scale(scale);
    draw(
      canvas,
      Rect.fromLTRB(-extra, 453 - size.height / scale, 576 + extra, 453),
    );
    canvas.restore();
  }

  void draw(Canvas canvas, Rect bounds);

  @override
  bool shouldRepaint(covariant _HeaderPainter oldDelegate) => false;
}

class _NightSky extends _HeaderPainter {
  const _NightSky();

  @override
  void draw(Canvas canvas, Rect bounds) {
    canvas.drawRect(bounds, Paint()..color = const Color(0xFF080A0E));
    final crescent = Path()
      ..moveTo(bounds.left, bounds.top)
      ..lineTo(242, bounds.top)
      ..cubicTo(
        206,
        bounds.top + 135,
        78,
        bounds.top + 116,
        bounds.left,
        bounds.top + 198,
      )
      ..close();
    canvas.drawPath(
      crescent,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF07090D), Color(0xFF0F1219), Color(0xFF292D38)],
        ).createShader(Rect.fromLTWH(0, bounds.top, 215, 180)),
    );
    final sky = Path()
      ..moveTo(142, 411)
      ..quadraticBezierTo(356, 14, 576, 14)
      ..lineTo(bounds.right, 14)
      ..lineTo(bounds.right, 453)
      ..close();
    canvas.drawPath(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B2332), Color(0xFF090B10), Color(0xFF292932)],
        ).createShader(bounds),
    );
    canvas.drawPath(
      Path()
        ..moveTo(bounds.left, 254)
        ..quadraticBezierTo(127, 272, 249, 425)
        ..lineTo(bounds.left, 425)
        ..close(),
      Paint()..color = const Color(0xFF1E212A),
    );
    canvas.drawPath(
      Path()
        ..moveTo(413, 453)
        ..quadraticBezierTo(466, 328, 576, 304)
        ..lineTo(bounds.right, 304)
        ..lineTo(bounds.right, 453)
        ..close(),
      Paint()..color = const Color(0xFFDBDCE4),
    );

    final chalk = Paint()
      ..color = _paper
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5.5;
    canvas.drawLine(const Offset(491, 258), const Offset(505, 238), chalk);
    canvas.drawLine(const Offset(501, 268), const Offset(523, 256), chalk);
    canvas.drawPath(
      Path()
        ..moveTo(106, 207)
        ..cubicTo(62, 197, 84, 173, 97, 188)
        ..cubicTo(103, 169, 123, 178, 106, 207),
      chalk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6,
    );
    canvas.drawPath(
      Path()
        ..moveTo(91, 54)
        ..quadraticBezierTo(92, 66, 103, 67)
        ..quadraticBezierTo(92, 68, 91, 80)
        ..quadraticBezierTo(90, 68, 79, 67)
        ..quadraticBezierTo(90, 66, 91, 54),
      chalk..style = PaintingStyle.fill,
    );
  }
}

class _CloudEdge extends _HeaderPainter {
  const _CloudEdge();

  @override
  void draw(Canvas canvas, Rect bounds) {
    final edge = Path()
      ..moveTo(bounds.left, 332)
      ..lineTo(0, 332)
      ..cubicTo(95, 305, 194, 332, 280, 351)
      ..cubicTo(421, 380, 515, 447, 576, 451)
      ..lineTo(bounds.right, 451)
      ..lineTo(bounds.right, 454)
      ..lineTo(bounds.left, 454)
      ..close();
    canvas.drawPath(
      edge,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEDEDF3), _paper],
        ).createShader(const Rect.fromLTWH(0, 317, 576, 126)),
    );
    canvas.clipPath(edge);
    final shadow = Paint()
      ..color = const Color(0x550B0F21)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    for (final paw in [const Offset(202, 354), const Offset(358, 388)]) {
      canvas.save();
      canvas.translate(paw.dx, paw.dy);
      canvas.rotate(.21);
      canvas.drawOval(const Rect.fromLTRB(-38, -8, 38, 5), shadow);
      canvas.restore();
    }
  }
}

class _EmailForm extends StatefulWidget {
  const _EmailForm();

  @override
  State<_EmailForm> createState() => _EmailFormState();
}

class _EmailFormState extends State<_EmailForm> {
  final _form = GlobalKey<FormState>();
  bool _hidePassword = true;

  void _signIn() {
    if (!(_form.currentState?.validate() ?? false)) return;
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Email sign-in is a preview.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Sign in with email',
                  style: TextStyle(
                    fontFamily: _loginFont,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    height: 1.17,
                    letterSpacing: -.2,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                          .hasMatch(value?.trim() ?? '')
                      ? null
                      : 'Enter a valid email address.',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _signIn(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: _hidePassword
                          ? 'Show password'
                          : 'Hide password',
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter your password.'
                      : null,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    textStyle: _buttonText,
                  ),
                  onPressed: _signIn,
                  child: const Text('Sign in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
