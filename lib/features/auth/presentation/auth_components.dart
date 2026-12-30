import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_spacing.dart';
import 'auth_art.dart';

class AuthThemeControl extends InheritedWidget {
  const AuthThemeControl({
    super.key,
    required this.onToggle,
    required super.child,
  });
  final VoidCallback onToggle;

  @override
  bool updateShouldNotify(AuthThemeControl oldWidget) =>
      oldWidget.onToggle != onToggle;
}

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.child,
    this.welcome = false,
    this.showBackButton = true,
    this.onBack,
  });

  final Widget child;
  final bool welcome;
  final bool showBackButton;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final control = context
        .dependOnInheritedWidgetOfExactType<AuthThemeControl>();
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                  child: Row(
                    children: [
                      if (welcome || !showBackButton)
                        const SizedBox(width: 48)
                      else
                        BackButton(onPressed: onBack),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CustomPaint(
                                size: const Size.square(30),
                                painter: WingMark(colors.primary),
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      const TextSpan(text: 'FinPilot'),
                                      TextSpan(
                                        text: ' AI',
                                        style: TextStyle(color: colors.primary),
                                      ),
                                    ],
                                  ),
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(
                                        fontSize: 21,
                                        letterSpacing: -.7,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (control != null)
                        IconButton(
                          tooltip: theme.brightness == Brightness.dark
                              ? 'Use light theme'
                              : 'Use dark theme',
                          onPressed: control.onToggle,
                          icon: const Icon(Icons.contrast_rounded, size: 22),
                        )
                      else
                        const SizedBox(width: 48),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      const padding = EdgeInsets.fromLTRB(
                        AppSpacing.xxl,
                        8,
                        AppSpacing.xxl,
                        AppSpacing.xxl,
                      );
                      return SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: padding,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (bounds.maxHeight - padding.vertical)
                                .clamp(0, double.infinity),
                          ),
                          child: child,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthHeading extends StatelessWidget {
  const AuthHeading(
    this.title, {
    super.key,
    this.description,
    this.center = false,
  });
  final String title;
  final String? description;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final align = center ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: align,
            style: theme.textTheme.displaySmall?.copyWith(letterSpacing: -.85),
          ),
        ),
        if (description != null) ...[
          const SizedBox(height: 8),
          Text(
            description!,
            textAlign: align,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class AuthLink extends StatelessWidget {
  const AuthLink(this.label, this.onPressed, {super.key});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      textStyle: Theme.of(context).textTheme.titleSmall,
    ),
    onPressed: onPressed,
    child: Text(label, textAlign: TextAlign.center),
  );
}

class AuthAction extends StatelessWidget {
  const AuthAction(
    this.label,
    this.onPressed, {
    super.key,
    this.busy = false,
    this.secondary = false,
    this.google = false,
    this.arrow = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool busy, secondary, google, arrow;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outlined = secondary || google;
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 54)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      foregroundColor: outlined
          ? WidgetStatePropertyAll(colors.onSurface)
          : null,
      backgroundColor: google ? WidgetStatePropertyAll(colors.surface) : null,
      textStyle: WidgetStatePropertyAll(
        Theme.of(context).textTheme.titleMedium,
      ),
    );
    final content = busy
        ? Semantics(
            liveRegion: true,
            label: '$label in progress',
            child: const SizedBox(width: 90, child: LinearProgressIndicator()),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (google) ...[
                const CustomPaint(
                  size: Size.square(20),
                  painter: _GoogleMark(),
                ),
                const SizedBox(width: 12),
              ],
              Flexible(child: Text(label, textAlign: TextAlign.center)),
              if (arrow) ...[
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 20),
              ],
            ],
          );
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton(
              style: style,
              onPressed: busy ? null : onPressed,
              child: content,
            )
          : FilledButton(
              style: style,
              onPressed: busy ? null : onPressed,
              child: content,
            ),
    );
  }
}

class _GoogleMark extends CustomPainter {
  const _GoogleMark();

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 24, size.height / 24);
    c.drawPath(
      Path()
        ..moveTo(22.56, 12.25)
        ..quadraticBezierTo(22.56, 11.1, 22.36, 10.2)
        ..lineTo(12, 10.2)
        ..lineTo(12, 14.45)
        ..lineTo(17.92, 14.45)
        ..quadraticBezierTo(17.55, 16.45, 15.72, 17.79)
        ..lineTo(19.28, 20.55)
        ..quadraticBezierTo(22.56, 17.65, 22.56, 12.25),
      Paint()..color = const Color(0xFF4285F4),
    );
    c.drawPath(
      Path()
        ..moveTo(12, 23)
        ..quadraticBezierTo(16.45, 23, 19.28, 20.55)
        ..lineTo(15.72, 17.79)
        ..cubicTo(12.15, 20.2, 7.4, 18.6, 5.85, 14.1)
        ..lineTo(2.17, 16.95)
        ..quadraticBezierTo(5.35, 23, 12, 23),
      Paint()..color = const Color(0xFF34A853),
    );
    c.drawPath(
      Path()
        ..moveTo(5.85, 14.1)
        ..quadraticBezierTo(5.15, 12, 5.85, 9.9)
        ..lineTo(2.17, 7.05)
        ..quadraticBezierTo(-.17, 12, 2.17, 16.95)
        ..close(),
      Paint()..color = const Color(0xFFFBBC05),
    );
    c.drawPath(
      Path()
        ..moveTo(12, 1)
        ..quadraticBezierTo(5.35, 1, 2.17, 7.05)
        ..lineTo(5.85, 9.9)
        ..cubicTo(7.45, 5.45, 12.75, 4, 16.16, 7.07)
        ..lineTo(19.32, 3.91)
        ..quadraticBezierTo(16.4, 1, 12, 1),
      Paint()..color = const Color(0xFFEA4335),
    );
  }

  @override
  bool shouldRepaint(_GoogleMark oldDelegate) => false;
}

/// Inline accessible banner for authentication errors and status feedback.
class AuthFeedbackBanner extends StatelessWidget {
  const AuthFeedbackBanner({
    super.key,
    required this.message,
    this.isError = true,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bg = isError ? colors.errorContainer : colors.primaryContainer;
    final fg = isError ? colors.onErrorContainer : colors.onPrimaryContainer;
    final icon = isError
        ? Icons.error_outline_rounded
        : Icons.check_circle_outline_rounded;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppSpacing.borderRadiusMd,
          border: Border.all(
            color: (isError ? colors.error : colors.primary)
                .withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
