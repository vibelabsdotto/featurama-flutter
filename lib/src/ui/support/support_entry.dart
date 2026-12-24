import 'package:cupertino_ui/cupertino_ui.dart';

import '../icons/featurama_icons.dart';
import '../strings/featurama_strings.dart';
import '../theme/featurama_theme.dart';

/// Row on the feedback screen that opens the support chat.
class SupportEntry extends StatelessWidget {
  const SupportEntry({
    required this.theme,
    required this.strings,
    required this.unreadCount,
    required this.onOpen,
    super.key,
  });

  final FeaturamaTheme theme;
  final FeaturamaStrings strings;
  final int unreadCount;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Semantics(
        container: true,
        button: true,
        enabled: onOpen != null,
        label: strings.supportEntry,
        value: unreadCount > 0
            ? strings.unreadMessages.replaceAll('{count}', '$unreadCount')
            : null,
        onTap: onOpen,
        excludeSemantics: true,
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          color: theme.card,
          disabledColor: theme.card,
          borderRadius: BorderRadius.circular(12),
          onPressed: onOpen,
          child: Row(
            children: [
              ChatIcon(size: 22, color: theme.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  strings.supportEntry,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: theme.text,
                  ),
                ),
              ),
              if (unreadCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: const ShapeDecoration(
                    color: Color(0xFFD70015),
                    shape: StadiumBorder(),
                  ),
                  child: Text(
                    unreadCount > 99 ? '99+' : '$unreadCount',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFFFFFF),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              ChevronRightIcon(size: 18, color: theme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
