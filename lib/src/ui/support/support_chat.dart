import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../featurama_client.dart';
import '../../models/project_config.dart';
import '../../models/support.dart';
import '../components/branding.dart';
import '../components/featurama_surface.dart';
import '../components/featurama_text_field.dart';
import '../icons/featurama_icons.dart';
import '../images/attachment_images.dart';
import '../images/picked_image.dart';
import '../strings/featurama_strings.dart';
import '../theme/featurama_theme.dart';
import '../utils/device_info.dart';
import 'support_chat_controller.dart';

const _pollInterval = Duration(seconds: 5);
const _maxMessageLength = 5000;

DateTime _dateOnly(DateTime time) => DateTime(time.year, time.month, time.day);

/// The support chat, used by the standalone screen and the feedback screen.
class SupportChat extends StatefulWidget {
  const SupportChat({
    required this.client,
    required this.theme,
    required this.strings,
    super.key,
    this.config,
    this.identifier,
    this.deviceInfo,
    this.onBack,
    this.embedded = false,
  });

  final FeaturamaClient client;
  final FeaturamaTheme theme;
  final FeaturamaStrings strings;
  final ProjectConfig? config;
  final String? identifier;
  final Map<String, dynamic>? deviceInfo;
  final VoidCallback? onBack;

  /// Whether the chat opened from the feedback screen, which shows a back
  /// instead of a close button.
  final bool embedded;

  /// Whether a chat is already open on top of the app.
  static bool get isOnTop =>
      _SupportChatState._mounted.any((state) => state._onTop);

  @override
  State<SupportChat> createState() => _SupportChatState();
}

class _SupportChatState extends State<SupportChat> with WidgetsBindingObserver {
  static final _mounted = <_SupportChatState>{};

  late SupportChatController _controller;
  late final TextEditingController _text;
  List<PickedImage> _images = [];
  Timer? _timer;
  bool _onTop = false;
  bool _polling = false;
  bool _picking = false;
  String? _composerError;

  @override
  void initState() {
    super.initState();
    _mounted.add(this);
    initializeDateFormatting();
    WidgetsBinding.instance.addObserver(this);
    _attach();
    _text = TextEditingController(text: _controller.draft);
  }

  void _attach() {
    _controller = SupportChatController.of(widget.client)
      ..config = widget.config ?? SupportChatController.of(widget.client).config
      ..addListener(_onChanged);
  }

  @override
  void didUpdateWidget(SupportChat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.client != widget.client) {
      _controller.removeListener(_onChanged);
      _attach();
      _text.text = _controller.draft;
      _images = [];
      _setPolling(false);
      _updatePolling();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _onTop =
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        TickerMode.valuesOf(context).enabled;
    _updatePolling();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _updatePolling();

  @override
  void dispose() {
    _mounted.remove(this);
    _setPolling(false);
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onChanged);
    _text.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  /// Polls only while the chat is on top, in an active tab and in foreground.
  void _updatePolling() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _setPolling(
      _onTop && (lifecycle == null || lifecycle == AppLifecycleState.resumed),
    );
  }

  void _setPolling(bool value) {
    if (value == _polling) return;
    _polling = value;
    if (value) {
      // Listeners must not run while this widget is still being built.
      scheduleMicrotask(_poll);
    } else {
      _timer?.cancel();
    }
  }

  Future<void> _poll() async {
    if (!_polling) return;
    await _controller.refresh();
    if (!_polling) return;
    _timer?.cancel();
    _timer = Timer(_pollInterval, _poll);
  }

  Future<void> _addImages() async {
    final config = _controller.config!.uploads;
    setState(() {
      _picking = true;
      _composerError = null;
    });
    final result = await pickImages(
      limit: config.maxPerMessage - _images.length,
      config: config,
      strings: widget.strings,
    );
    if (!mounted) return;
    setState(() {
      _picking = false;
      _images = [..._images, ...result.images];
      _composerError = result.error;
    });
  }

  void _send() {
    final content = _text.text.trim();
    if (content.isEmpty && _images.isEmpty) return;
    if (content.length > _maxMessageLength) {
      setState(() => _composerError = widget.strings.messageTooLong);
      return;
    }
    _controller.send(
      OutgoingMessage(
        content: content,
        images: _images,
        identifier: widget.identifier,
        deviceInfo: collectDeviceInfo(context, widget.deviceInfo),
      ),
    );
    _text.clear();
    _controller.draft = '';
    setState(() {
      _images = [];
      _composerError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final s = widget.strings;
    final c = _controller;
    final ready = c.config != null;
    return FeaturamaSurface(
      theme: t,
      child: Column(
        children: [
          _header(),
          if (ready && c.isAvailable && c.problem != null)
            _Banner(text: _problemText(c.problem!), theme: t),
          Expanded(
            child: !c.isAvailable
                ? _Notice(theme: t, title: s.supportUnavailable)
                : !ready && c.problem != null
                ? _Notice(
                    theme: t,
                    title: _problemText(c.problem!),
                    action: s.retry,
                    onAction: c.refresh,
                  )
                : !c.loaded && c.problem == null && c.outbox.isEmpty
                ? Center(
                    child: Semantics(
                      label: s.loading,
                      child: CupertinoActivityIndicator(color: t.accent),
                    ),
                  )
                : c.messages.isEmpty && c.outbox.isEmpty
                ? _Notice(
                    theme: t,
                    title: s.supportEmpty,
                    hint: s.supportEmptyHint,
                    icon: ChatIcon(size: 40, color: t.accent),
                  )
                : _messageList(),
          ),
          if (ready && c.isAvailable) _composer(),
          if (widget.embedded == false &&
              (c.config?.branding.showBranding ?? false) &&
              MediaQuery.viewInsetsOf(context).bottom == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Center(child: Branding(theme: t)),
            ),
        ],
      ),
    );
  }

  String _problemText(SupportProblem problem) => switch (problem) {
    SupportProblem.offline => widget.strings.offline,
    SupportProblem.unauthorized => widget.strings.authError,
    SupportProblem.server => widget.strings.error,
  };

  Widget _header() {
    final t = widget.theme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: widget.onBack == null
                ? null
                : Semantics(
                    label: widget.embedded
                        ? widget.strings.back
                        : widget.strings.close,
                    child: CupertinoButton(
                      padding: const EdgeInsets.all(8),
                      onPressed: widget.onBack,
                      child: widget.embedded
                          ? ChevronLeftIcon(size: 24, color: t.text)
                          : CloseIcon(size: 24, color: t.text),
                    ),
                  ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                widget.strings.supportTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _messageList() {
    final rows = <Widget>[];
    DateTime? day;
    void separate(DateTime time) {
      final date = _dateOnly(time);
      if (date == day) return;
      day = date;
      rows.add(_dateSeparator(date));
    }

    for (final (index, message) in _controller.messages.indexed) {
      final time = message.createdAt.toLocal();
      separate(time);
      final local = _controller.sentImages[message.clientMessageId];
      rows.add(
        _Bubble(
          key: ValueKey(message.clientMessageId ?? message.id),
          theme: widget.theme,
          strings: widget.strings,
          fromUser: message.role == SupportMessageRole.user,
          content: message.content,
          status: _formatTime(time),
          images: local == null && message.attachments.isEmpty
              ? null
              : AttachmentImages(
                  theme: widget.theme,
                  strings: widget.strings,
                  attachments: message.attachments,
                  local: local,
                ),
          announce:
              index == _controller.messages.length - 1 &&
              message.role == SupportMessageRole.developer,
        ),
      );
    }
    for (final message in _controller.outbox) {
      separate(message.createdAt);
      rows.add(
        _Bubble(
          key: ValueKey(message.clientMessageId),
          theme: widget.theme,
          strings: widget.strings,
          fromUser: true,
          content: message.content,
          status: message.failed
              ? widget.strings.messageFailed
              : widget.strings.messageSending,
          images: message.images.isEmpty
              ? null
              : AttachmentImages(
                  theme: widget.theme,
                  strings: widget.strings,
                  local: message.images,
                ),
          onRetry: message.failed ? () => _controller.retry(message) : null,
        ),
      );
    }
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: rows.length,
      itemBuilder: (_, index) => rows[rows.length - 1 - index],
      findChildIndexCallback: (key) {
        final index = rows.indexWhere((row) => row.key == key);
        return index < 0 ? null : rows.length - 1 - index;
      },
    );
  }

  String get _dateLocale =>
      Intl.verifiedLocale(
        widget.strings.locale,
        DateFormat.localeExists,
        onFailure: (_) => 'en',
      ) ??
      'en';

  String _formatTime(DateTime time) =>
      (MediaQuery.alwaysUse24HourFormatOf(context)
              ? DateFormat.Hm(_dateLocale)
              : DateFormat.jm(_dateLocale))
          .format(time);

  Widget _dateSeparator(DateTime date) {
    final today = _dateOnly(DateTime.now());
    final label = date == today
        ? widget.strings.today
        : date == DateTime(today.year, today.month, today.day - 1)
        ? widget.strings.yesterday
        : date.year == today.year
        ? DateFormat.MMMMd(_dateLocale).format(date)
        : DateFormat.yMMMMd(_dateLocale).format(date);
    return Padding(
      key: ValueKey(date),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Semantics(
        header: true,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: widget.theme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _composer() {
    final t = widget.theme;
    final s = widget.strings;
    final uploads = _controller.config!.uploads;
    final canAdd = !_picking && _images.length < uploads.maxPerMessage;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_composerError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _composerError!,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
          if (_images.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: PickedImageStrip(
                theme: t,
                strings: s,
                images: _images,
                onRemove: (image) => setState(
                  () => _images = [
                    for (final item in _images)
                      if (item != image) item,
                  ],
                ),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (uploads.enabled)
                Semantics(
                  label: s.addImage,
                  child: CupertinoButton(
                    padding: const EdgeInsets.all(10),
                    onPressed: canAdd ? _addImages : null,
                    child: _picking
                        ? CupertinoActivityIndicator(color: t.accent)
                        : PhotoIcon(
                            size: 24,
                            color: canAdd ? t.accent : t.textSecondary,
                          ),
                  ),
                )
              else
                const SizedBox(width: 8),
              Expanded(
                child: FeaturamaTextField(
                  theme: t,
                  controller: _text,
                  label: s.messagePlaceholder,
                  minLines: 1,
                  maxLines: 5,
                  color: t.card,
                  borderRadius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  onChanged: (value) => _controller.draft = value,
                ),
              ),
              ListenableBuilder(
                listenable: _text,
                builder: (_, _) {
                  final canSend =
                      _text.text.trim().isNotEmpty || _images.isNotEmpty;
                  return Semantics(
                    label: s.sendMessage,
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      onPressed: canSend ? _send : null,
                      child: Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: canSend ? t.accent : t.gray100,
                          shape: BoxShape.circle,
                        ),
                        child: SendIcon(
                          size: 22,
                          color: canSend ? t.accentForeground : t.textSecondary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.theme,
    required this.strings,
    required this.fromUser,
    required this.content,
    required this.status,
    super.key,
    this.images,
    this.onRetry,
    this.announce = false,
  });

  final FeaturamaTheme theme;
  final FeaturamaStrings strings;
  final bool fromUser;
  final String content;
  final String status;
  final Widget? images;
  final VoidCallback? onRetry;
  final bool announce;

  @override
  Widget build(BuildContext context) {
    final side = fromUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Align(
      alignment: fromUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: side,
            children: [
              if (images != null) ...[
                images!,
                if (content.isNotEmpty) const SizedBox(height: 6),
              ],
              Semantics(
                container: true,
                liveRegion: announce,
                button: onRetry != null,
                label: [
                  fromUser ? strings.youAuthor : strings.teamAuthor,
                  if (content.isNotEmpty) content,
                  status,
                ].join(', '),
                onTap: onRetry,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onRetry,
                  child: Column(
                    crossAxisAlignment: side,
                    children: [
                      if (content.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: fromUser ? theme.accent : theme.card,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            content,
                            style: TextStyle(
                              color: fromUser
                                  ? theme.accentForeground
                                  : theme.text,
                              height: 1.35,
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 3, 4, 0),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 12,
                            color: onRetry == null
                                ? theme.textSecondary
                                : CupertinoColors.systemRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.theme});

  final String text;
  final FeaturamaTheme theme;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: theme.gray100,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13),
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.theme,
    required this.title,
    this.hint,
    this.icon,
    this.action,
    this.onAction,
  });

  final FeaturamaTheme theme;
  final String title;
  final String? hint;
  final Widget? icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          if (icon != null) ...[icon!, const SizedBox(height: 16)],
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          if (hint != null) ...[
            const SizedBox(height: 8),
            Text(
              hint!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: theme.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (action != null)
            CupertinoButton(
              onPressed: onAction,
              child: Text(action!, style: TextStyle(color: theme.accent)),
            ),
        ],
      ),
    ),
  );
}
