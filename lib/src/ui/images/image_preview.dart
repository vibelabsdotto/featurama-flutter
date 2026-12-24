import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../icons/featurama_icons.dart';
import '../strings/featurama_strings.dart';

/// Shows [image] full screen with pinch to zoom.
Future<void> showImagePreview(
  BuildContext context,
  ImageProvider image,
  FeaturamaStrings strings,
) {
  FocusManager.instance.primaryFocus?.unfocus();
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      fullscreenDialog: true,
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (context, _, _) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: ColoredBox(
          color: const Color(0xFF000000),
          child: Stack(
            fit: StackFit.expand,
            children: [
              InteractiveViewer(
                maxScale: 5,
                child: Image(
                  image: image,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progress) => progress == null
                      ? child
                      : const Center(
                          child: CupertinoActivityIndicator(
                            color: Color(0xFFFFFFFF),
                          ),
                        ),
                  errorBuilder: (_, _, _) => Center(
                    child: Text(
                      strings.imageLoadError,
                      style: const TextStyle(
                        color: Color(0xFFFFFFFF),
                        fontSize: 16,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: Semantics(
                    label: strings.close,
                    child: CupertinoButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0x99000000),
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(8),
                          child: CloseIcon(size: 24, color: Color(0xFFFFFFFF)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
