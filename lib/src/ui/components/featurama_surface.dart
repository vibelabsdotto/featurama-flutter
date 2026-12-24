import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../theme/featurama_theme.dart';

/// Shared full-screen background. It works with and without a surrounding
/// Scaffold: it keeps content above the keyboard and sets readable defaults.
class FeaturamaSurface extends StatelessWidget {
  const FeaturamaSurface({required this.theme, required this.child, super.key});

  final FeaturamaTheme theme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final brightness = theme.brightness;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarBrightness: brightness,
        statusBarIconBrightness: brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: CupertinoTheme(
        data: CupertinoThemeData(
          brightness: brightness,
          primaryColor: theme.accent,
        ),
        child: DefaultTextStyle(
          style: TextStyle(
            color: theme.text,
            fontSize: 16,
            decoration: TextDecoration.none,
          ),
          child: ColoredBox(
            color: theme.background,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: SafeArea(child: child),
            ),
          ),
        ),
      ),
    );
  }
}
