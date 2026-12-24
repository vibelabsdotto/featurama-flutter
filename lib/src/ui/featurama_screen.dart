import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';

import '../featurama_client.dart';
import '../exceptions/featurama_exception.dart';
import 'components/request_detail.dart';
import '../models/create_request_dto.dart';
import '../models/feature_request.dart';
import '../models/paginated_response.dart';
import '../models/project_config.dart';
import 'images/picked_image.dart';
import 'support/support_chat.dart';
import 'support/support_entry.dart';
import 'theme/create_theme.dart';
import 'theme/featurama_theme.dart';
import 'strings/featurama_strings.dart';

import 'utils/shipped_review.dart';
import 'components/featurama_surface.dart';
import 'components/shipped_review_card.dart';
import 'components/header.dart';
import 'components/filter_tabs.dart';
import 'components/create_request_form.dart';
import 'components/request_list.dart';
import 'components/branding.dart';

/// A pre-built full-screen widget for displaying and managing feature requests.
///
/// This widget provides a complete UI including:
/// - Header with close and add buttons
/// - Filter tabs (New, Planned, In Progress, Done)
/// - Feature request list with voting
/// - Create request form with images
/// - Entry to the support chat with an unread badge, when enabled
/// - Review card after a wish of this user went live
///
/// Example:
/// ```dart
/// FeaturamaScreen(
///   client: FeaturamaClient(apiKey: 'fm_live_xxx'),
///   accentColor: Colors.indigo,
///   brightness: Brightness.light,
///   onClose: () => Navigator.of(context).pop(),
/// )
/// ```
class FeaturamaScreen extends StatefulWidget {
  /// Creates a new [FeaturamaScreen].
  const FeaturamaScreen({
    required this.client,
    super.key,
    this.accentColor = const Color(0xFF007AFF),
    this.brightness = Brightness.light,
    this.onClose,
    this.strings,
    this.submitterIdentifier,
    this.initialRequestId,
    this.deviceInfo,
    this.onRequestShipped,
  });

  /// The Featurama API client to use for data fetching.
  final FeaturamaClient client;

  /// Accent color for the UI theme. Defaults to iOS blue (#007AFF).
  final Color accentColor;

  /// Brightness of the UI (light or dark). Defaults to light.
  final Brightness brightness;

  /// Called when the user taps close. If null, no close button is shown.
  final VoidCallback? onClose;

  /// Texts to use. Defaults to the bundled strings of the device language.
  final FeaturamaStrings? strings;

  /// Uses this identity for listing, submission and voting. Defaults to
  /// [FeaturamaClient.currentIdentifier].
  final String? submitterIdentifier;

  /// Opens this request right away, for example after a tapped notification.
  final String? initialRequestId;

  /// Additional details for support messages, for example `appVersion`.
  final Map<String, dynamic>? deviceInfo;

  /// Called when a request the user submitted or voted for went live.
  ///
  /// It follows the rules of the built-in review card: once per request and at
  /// most every 90 days. Use it to show the native review prompt. It also fires
  /// when the project has no store link and therefore no card.
  final ValueChanged<FeatureRequest>? onRequestShipped;

  @override
  State<FeaturamaScreen> createState() => _FeaturamaScreenState();
}

class _FeaturamaScreenState extends State<FeaturamaScreen> {
  late FeaturamaTheme _theme;
  String _activeFilter = 'new';
  bool _isAdding = false;
  bool _isSubmitting = false;
  FeatureRequest? _selected;
  String? _voterId;
  PaginatedResponse<FeatureRequest>? _data;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  String? _voteError;
  final Set<String> _votingIds = {};
  ProjectConfig? _config;
  bool _isConfigLoading = true;
  late String? _initialRequestId = widget.initialRequestId;
  bool _showChat = false;
  int _unreadCount = 0;
  bool _shippedChecked = false;
  ShippedRequest? _shipped;
  bool _shippedReported = false;
  int _sessionVersion = 0;
  int _loadVersion = 0;
  int _configVersion = 0;
  int _identityVersion = 0;

  FeaturamaStrings get _strings =>
      widget.strings ??
      FeaturamaStrings.forLocale(View.of(context).platformDispatcher.locale);

  String? get _storeUrl =>
      storeReviewUrl(_config?.reviewLinks, defaultTargetPlatform);

  bool get _showBranding => _config?.branding.showBranding ?? true;

  @override
  void initState() {
    super.initState();
    _theme = createTheme(widget.accentColor, widget.brightness);
    _initVoterId();
    _loadConfig();
  }

  @override
  void didUpdateWidget(FeaturamaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _theme = createTheme(widget.accentColor, widget.brightness);
    if (oldWidget.client != widget.client ||
        oldWidget.submitterIdentifier != widget.submitterIdentifier) {
      _sessionVersion++;
      _loadVersion++;
      _voterId = null;
      _data = null;
      _config = null;
      _error = null;
      _voteError = null;
      _isAdding = false;
      _isSubmitting = false;
      _selected = null;
      _showChat = false;
      _unreadCount = 0;
      _shippedChecked = false;
      _shipped = null;
      _shippedReported = false;
      _isLoading = true;
      _isLoadingMore = false;
      _votingIds.clear();
      _initVoterId();
      _loadConfig();
    }
  }

  Future<void> _loadConfig() async {
    if (!mounted) return;
    final version = ++_configVersion;
    setState(() => _isConfigLoading = true);
    try {
      final config = await widget.client.getConfig();
      if (mounted && version == _configVersion) {
        setState(() => _config = config);
      }
    } catch (_) {
      if (mounted && version == _configVersion) {
        setState(() => _config = null);
      }
    } finally {
      if (mounted && version == _configVersion) {
        setState(() => _isConfigLoading = false);
        unawaited(_loadUnreadCount());
        unawaited(_checkShipped());
      }
    }
  }

  Future<void> _loadUnreadCount() async {
    if (!(_config?.support.enabled ?? false)) return;
    final session = _sessionVersion;
    try {
      final count = await widget.client.getUnreadSupportCount();
      if (mounted && session == _sessionVersion && !_showChat) {
        setState(() => _unreadCount = count);
      }
    } catch (_) {
      // The badge is optional.
    }
  }

  /// Runs once per visit, after the identity and the config are known.
  Future<void> _checkShipped() async {
    if (_shippedChecked || _config == null || _voterId == null) return;
    _shippedChecked = true;
    final session = _sessionVersion;
    try {
      final shipped = await findShippedRequest(
        widget.client,
        _voterId!,
        canNotify: _storeUrl != null || widget.onRequestShipped != null,
      );
      if (shipped == null || !mounted || session != _sessionVersion) return;
      if (_storeUrl == null) {
        // Without a card, the callback is all there is.
        _reportShipped(shipped);
      } else {
        setState(() => _shipped = shipped);
      }
    } catch (_) {
      // The review card must never affect the board.
    }
  }

  /// Uses up the 90 days, so it must only run once the user got something.
  void _reportShipped(ShippedRequest shipped) {
    if (_shippedReported) return;
    _shippedReported = true;
    markShippedShown(shipped.request.id).ignore();
    widget.onRequestShipped?.call(shipped.request);
  }

  Future<void> _openInitialRequest() async {
    final id = _initialRequestId;
    if (id == null) return;
    _initialRequestId = null;
    final session = _sessionVersion;
    try {
      for (var page = 1; page <= 3; page++) {
        final result = await widget.client.getRequests(
          page: page,
          pageSize: 100,
          submitterIdentifier: _voterId,
        );
        if (!mounted || session != _sessionVersion) return;
        for (final request in result.items) {
          if (request.id == id) {
            setState(() => _selected = request);
            return;
          }
        }
        if (!result.hasNextPage) return;
      }
    } catch (_) {
      // The board stays usable and shows its own error.
    }
  }

  void _closeChat() {
    if (!mounted) return;
    setState(() {
      _showChat = false;
      _unreadCount = 0;
    });
    _loadUnreadCount();
  }

  Future<void> _initVoterId() async {
    if (!mounted) return;
    final version = ++_identityVersion;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final id =
          widget.submitterIdentifier ?? await widget.client.currentIdentifier();
      if (!mounted || version != _identityVersion) return;
      if (id.trim().isEmpty) throw StateError('Empty submitter identifier');
      setState(() => _voterId = id);
      unawaited(_checkShipped());
      unawaited(_openInitialRequest());
      await _loadData();
    } catch (_) {
      if (mounted && version == _identityVersion) {
        setState(() {
          _error = _strings.error;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    await Future.wait([
      _loadConfig(),
      _voterId == null ? _initVoterId() : _loadData(),
    ]);
  }

  Future<void> _loadData({bool loadMore = false}) async {
    if (!mounted || _voterId == null) return;
    if (loadMore &&
        (_isLoading || _isLoadingMore || !(_data?.hasNextPage ?? false))) {
      return;
    }
    final version = ++_loadVersion;
    final previous = _data;
    final page = loadMore ? previous!.page + 1 : 1;
    setState(() {
      _isLoading = !loadMore;
      _isLoadingMore = loadMore;
      _error = null;
    });
    try {
      final result = await widget.client.getRequests(
        page: page,
        pageSize: 20,
        filter: _activeFilter,
        submitterIdentifier: _voterId!,
      );
      if (!mounted || version != _loadVersion) return;
      final items = <String, FeatureRequest>{
        if (loadMore)
          for (final item in previous!.items) item.id: item,
        for (final item in result.items) item.id: item,
      };
      setState(() {
        _data = PaginatedResponse(
          items: items.values.toList(),
          totalCount: result.totalCount,
          page: result.page,
          pageSize: result.pageSize,
        );
      });
    } catch (error) {
      if (mounted && version == _loadVersion) {
        setState(
          () => _error = error is UnauthorizedException
              ? _strings.authError
              : _strings.error,
        );
      }
    } finally {
      if (mounted && version == _loadVersion) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _handleSubmit(
    String title,
    String description,
    String? email,
    List<PickedImage> images,
  ) async {
    if (_voterId == null || _config == null || _isConfigLoading) {
      throw StateError('Submission settings are not ready');
    }
    final session = _sessionVersion;
    try {
      await widget.client.createRequest(
        CreateRequestDto(
          title: title,
          description: description,
          submitterIdentifier: _voterId!,
          email: email,
          deviceInfo: widget.deviceInfo,
          attachmentIds: await uploadImages(widget.client, images),
        ),
      );
    } on ValidationException {
      // The server may have dropped images that were uploaded long ago.
      for (final image in images) {
        image.attachmentId = null;
      }
      rethrow;
    }
    if (!mounted || session != _sessionVersion) return;
    setState(() {
      _isAdding = false;
      _isSubmitting = false;
      _activeFilter = 'new';
      _data = null;
      _voteError = null;
    });
    await _loadData();
  }

  Future<void> _handleToggleVote(String requestId) async {
    if (!mounted || _voterId == null || _votingIds.contains(requestId)) return;
    final requests = _data?.items.where((item) => item.id == requestId);
    if (requests == null || requests.isEmpty || !requests.first.isApproved) {
      return;
    }
    final request = requests.first;
    final session = _sessionVersion;
    setState(() {
      _votingIds.add(requestId);
      _voteError = null;
    });
    try {
      if (request.hasVoted) {
        await widget.client.removeVote(requestId, _voterId!);
      } else {
        await widget.client.vote(requestId, _voterId!);
      }
      if (mounted && session == _sessionVersion) {
        await _loadData();
      }
    } catch (_) {
      if (mounted && session == _sessionVersion) {
        setState(() => _voteError = _strings.voteError);
      }
    } finally {
      if (mounted && session == _sessionVersion) {
        setState(() => _votingIds.remove(requestId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _sessionVersion;
    if (_showChat) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _closeChat();
        },
        child: SupportChat(
          client: widget.client,
          theme: _theme,
          strings: _strings,
          config: _config,
          identifier: _voterId,
          deviceInfo: widget.deviceInfo,
          onBack: _closeChat,
          embedded: true,
        ),
      );
    }
    if (_selected != null && _voterId != null) {
      return RequestDetail(
        key: ValueKey('$session:${_selected!.id}'),
        client: widget.client,
        request: _selected!,
        viewer: _voterId!,
        showBranding: _showBranding,
        theme: _theme,
        strings: _strings,
        onBack: () {
          if (!mounted || session != _sessionVersion) return;
          setState(() => _selected = null);
          _loadData();
        },
        onChanged: (updated) {
          if (!mounted || session != _sessionVersion) return;
          setState(() => _selected = updated);
        },
      );
    }
    // While typing a request, the form needs the space above the keyboard.
    final isTyping = _isAdding && MediaQuery.viewInsetsOf(context).bottom > 0;
    return FeaturamaSurface(
      theme: _theme,
      child: Column(
        children: [
          Header(
            theme: _theme,
            strings: _strings,
            onClose: _isSubmitting ? null : widget.onClose,
            onAdd: _voterId == null || _isAdding
                ? null
                : () => setState(() => _isAdding = true),
          ),
          if (!_isAdding && (_config?.support.enabled ?? false))
            SupportEntry(
              theme: _theme,
              strings: _strings,
              unreadCount: _unreadCount,
              onOpen: _voterId == null
                  ? null
                  : () => setState(() => _showChat = true),
            ),
          FilterTabs(
            theme: _theme,
            strings: _strings,
            activeFilter: _activeFilter,
            onFilterChanged: (filter) {
              if (filter == _activeFilter) return;
              setState(() {
                _activeFilter = filter;
                _data = null;
                _voteError = null;
              });
              _loadData();
            },
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  if (_isAdding)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight * (isTyping ? 1 : 0.6),
                      ),
                      child: SingleChildScrollView(
                        child: CreateRequestForm(
                          key: ValueKey(_sessionVersion),
                          theme: _theme,
                          strings: _strings,
                          emailCollection: _config?.emailCollection ?? 'none',
                          uploads: _config?.uploads,
                          enabled: _config != null && !_isConfigLoading,
                          settingsMessage: _isConfigLoading
                              ? _strings.loading
                              : _config == null
                              ? _strings.configError
                              : null,
                          onRetrySettings: _isConfigLoading
                              ? null
                              : _loadConfig,
                          onBusyChanged: (busy) {
                            if (mounted && session == _sessionVersion) {
                              setState(() => _isSubmitting = busy);
                            }
                          },
                          onSubmit: (title, description, email, images) {
                            if (!mounted || session != _sessionVersion) {
                              throw StateError('Viewer changed');
                            }
                            return _handleSubmit(
                              title,
                              description,
                              email,
                              images,
                            );
                          },
                          onCancel: () => setState(() => _isAdding = false),
                        ),
                      ),
                    ),
                  if (_voteError != null && !isTyping)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _voteError!,
                          style: TextStyle(
                            color: _theme.text,
                            fontSize: 14,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                  if (!isTyping)
                    RequestList(
                      theme: _theme,
                      strings: _strings,
                      header: _shipped == null || _storeUrl == null
                          ? null
                          : ShippedReviewCard(
                              theme: _theme,
                              strings: _strings,
                              shipped: _shipped!,
                              storeUrl: _storeUrl!,
                              onOpen: _isAdding
                                  ? null
                                  : () => setState(
                                      () => _selected = _shipped!.request,
                                    ),
                              onDismiss: () => setState(() => _shipped = null),
                              onShown: () => _reportShipped(_shipped!),
                            ),
                      data: _data,
                      isLoading: _isLoading,
                      isLoadingMore: _isLoadingMore,
                      error: _error,
                      votingIds: _votingIds,
                      onToggleVote: _handleToggleVote,
                      onOpen: _isAdding || _votingIds.isNotEmpty
                          ? null
                          : (request) {
                              if (!mounted || session != _sessionVersion) {
                                return;
                              }
                              setState(() => _selected = request);
                            },
                      onRefresh: _refresh,
                      onLoadMore: () => _loadData(loadMore: true),
                    ),
                ],
              ),
            ),
          ),
          if (_showBranding && !isTyping)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Center(child: Branding(theme: _theme)),
            ),
        ],
      ),
    );
  }
}
