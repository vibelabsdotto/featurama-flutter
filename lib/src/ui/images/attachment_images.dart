import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../../models/featurama_attachment.dart';
import '../icons/featurama_icons.dart';
import '../strings/featurama_strings.dart';
import '../theme/featurama_theme.dart';
import 'image_preview.dart';
import 'picked_image.dart';

/// Tappable thumbnails of sent images.
class AttachmentImages extends StatelessWidget {
  const AttachmentImages({
    required this.theme,
    required this.strings,
    super.key,
    this.attachments = const [],
    this.local,
  });

  final FeaturamaTheme theme;
  final FeaturamaStrings strings;
  final List<FeaturamaAttachment> attachments;

  /// The same images from memory, used while and after they are sent.
  final List<PickedImage>? local;

  @override
  Widget build(BuildContext context) {
    final images = [
      if (local != null)
        for (final image in local!)
          (MemoryImage(image.bytes) as ImageProvider, 1.0)
      else
        for (final item in attachments)
          (
            NetworkImage(item.url) as ImageProvider,
            item.width != null && item.height != null && item.height! > 0
                ? (item.width! / item.height!).clamp(0.6, 1.6)
                : 1.0,
          ),
    ];
    final single = images.length == 1;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (index, (image, ratio)) in images.indexed)
          Semantics(
            button: true,
            image: true,
            label: images.length > 1
                ? '${strings.openImage} ${index + 1}/${images.length}'
                : strings.openImage,
            excludeSemantics: true,
            onTap: () => showImagePreview(context, image, strings),
            child: GestureDetector(
              onTap: () => showImagePreview(context, image, strings),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: single ? 200 : 96,
                  height: single ? max(125, 200 / ratio) : 96,
                  color: theme.secondary,
                  child: Image(
                    // Thumbnails do not need the full 2048 px in memory.
                    image: ResizeImage(
                      image,
                      width: 800,
                      height: 800,
                      policy: ResizeImagePolicy.fit,
                    ),
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => Center(
                      child: PhotoIcon(size: 28, color: theme.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Selected images before sending, each with a remove button.
class PickedImageStrip extends StatelessWidget {
  const PickedImageStrip({
    required this.theme,
    required this.strings,
    required this.images,
    required this.onRemove,
    super.key,
  });

  final FeaturamaTheme theme;
  final FeaturamaStrings strings;
  final List<PickedImage> images;

  /// Null while the images are being sent.
  final ValueChanged<PickedImage>? onRemove;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (index, image) in images.indexed)
          SizedBox(
            width: 76,
            height: 76,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      image.bytes,
                      cacheWidth: 240,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: Semantics(
                    label: '${strings.removeImage} ${index + 1}',
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: onRemove == null
                          ? null
                          : () => onRemove!(image),
                      child: const Align(
                        alignment: AlignmentDirectional.topEnd,
                        child: Padding(
                          padding: EdgeInsets.all(4),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color(0xB3000000),
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(4),
                              child: CloseIcon(
                                size: 14,
                                color: Color(0xFFFFFFFF),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
