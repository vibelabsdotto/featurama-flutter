import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../icons/featurama_icons.dart';
import '../strings/featurama_strings.dart';
import '../theme/featurama_theme.dart';
import '../utils/shipped_review.dart';

/// Dismissible card that asks for a store review after a wish went live.
class ShippedReviewCard extends StatefulWidget {
  const ShippedReviewCard({
    required this.theme,
    required this.strings,
    required this.shipped,
    required this.storeUrl,
    required this.onOpen,
    required this.onDismiss,
    required this.onShown,
    super.key,
  });

  final FeaturamaTheme theme;
  final FeaturamaStrings strings;
  final ShippedRequest shipped;
  final String storeUrl;
  final VoidCallback? onOpen;
  final VoidCallback onDismiss;

  /// Called after the card was on screen for the first time.
  final VoidCallback onShown;

  @override
  State<ShippedReviewCard> createState() => _ShippedReviewCardState();
}

class _ShippedReviewCardState extends State<ShippedReviewCard> {
  bool _opening = false;
  bool _openFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown();
    });
  }

  Future<void> _openStore() async {
    if (_opening) return;
    _opening = true;
    setState(() => _openFailed = false);
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(widget.storeUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Shown as an error below.
    }
    _opening = false;
    if (mounted && !opened) setState(() => _openFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final s = widget.strings;
    final (:request, :isOwn) = widget.shipped;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: t.accentLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.borderAccent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onOpen,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isOwn ? s.shippedTitleOwn : s.shippedTitleVoted,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.shippedBody.replaceAll('{title}', request.title),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: t.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Semantics(
                label: s.close,
                child: CupertinoButton(
                  padding: const EdgeInsets.all(2),
                  alignment: Alignment.topRight,
                  onPressed: widget.onDismiss,
                  child: CloseIcon(size: 18, color: t.textSecondary),
                ),
              ),
            ],
          ),
          Semantics(
            link: true,
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _openStore,
              child: Text(
                s.rateApp,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: t.accent,
                ),
              ),
            ),
          ),
          if (_openFailed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  s.rateOpenError,
                  style: TextStyle(fontSize: 13, color: t.text),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
