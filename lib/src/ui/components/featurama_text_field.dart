import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/featurama_theme.dart';

/// Text field in the Featurama style with an accessible label.
class FeaturamaTextField extends StatelessWidget {
  const FeaturamaTextField({
    required this.theme,
    required this.controller,
    required this.label,
    super.key,
    this.minLines,
    this.maxLines = 1,
    this.enabled = true,
    this.email = false,
    this.color,
    this.borderRadius = 8,
    this.padding = const EdgeInsets.all(14),
    this.onChanged,
  });

  final FeaturamaTheme theme;
  final TextEditingController controller;
  final String label;
  final int? minLines;
  final int maxLines;
  final bool enabled;
  final bool email;
  final Color? color;
  final double borderRadius;
  final EdgeInsets padding;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final multiline = maxLines > 1;
    return ListenableBuilder(
      listenable: controller,
      // The visible placeholder is the label of an empty field.
      builder: (_, child) => Semantics(
        label: controller.text.isEmpty ? null : label,
        child: child,
      ),
      child: CupertinoTextField(
        controller: controller,
        placeholder: label,
        placeholderStyle: TextStyle(fontSize: 16, color: theme.textSecondary),
        style: TextStyle(fontSize: 16, color: theme.text),
        cursorColor: theme.accent,
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? theme.secondary,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        minLines: minLines,
        maxLines: maxLines,
        enabled: enabled,
        onChanged: onChanged,
        keyboardType: email
            ? TextInputType.emailAddress
            : multiline
            ? TextInputType.multiline
            : TextInputType.text,
        textInputAction: multiline
            ? TextInputAction.newline
            : TextInputAction.next,
        textCapitalization: email
            ? TextCapitalization.none
            : TextCapitalization.sentences,
        autocorrect: !email,
        contextMenuBuilder: _contextMenu,
      ),
    );
  }

  // The menu lives in the host app's overlay. Apps that do not use cupertino_ui
  // themselves have no matching localizations there.
  static Widget _contextMenu(BuildContext context, EditableTextState state) {
    if (SystemContextMenu.isSupportedByField(state)) {
      return SystemContextMenu.editableText(editableTextState: state);
    }
    return Localizations.override(
      context: context,
      delegates: const [
        GlobalCupertinoLocalizations.delegate,
        DefaultCupertinoLocalizations.delegate,
      ],
      child: Builder(
        builder: (_) => CupertinoAdaptiveTextSelectionToolbar.editableText(
          editableTextState: state,
        ),
      ),
    );
  }
}
