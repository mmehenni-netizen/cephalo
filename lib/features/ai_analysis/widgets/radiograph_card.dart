import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import 'analysis_error_view.dart';
import 'analysis_loading_view.dart';
import 'circle_icon_button.dart';
import 'radiograph_viewer.dart';
import 'section_card.dart';

class RadiographCard extends StatefulWidget {
  const RadiographCard({
    super.key,
    required this.imageProvider,
    required this.landmarks,
    this.isDemo = false,
    this.isAnalyzing = false,
    this.detectionError,
    this.onRetryDetection,
    this.selectedLandmarkIndex,
    this.onSelectLandmark,
    this.onNudgeSelected,
    this.onUndo,
    this.onRedo,
    this.onResetToAi,
    this.canUndo = false,
    this.canRedo = false,
    this.canResetToAi = false,
  });

  final ImageProvider imageProvider;
  final List<Offset> landmarks;
  final bool isDemo;
  final bool isAnalyzing;
  final String? detectionError;
  final VoidCallback? onRetryDetection;
  final int? selectedLandmarkIndex;
  final ValueChanged<int>? onSelectLandmark;
  final ValueChanged<Offset>? onNudgeSelected;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;
  final VoidCallback? onResetToAi;
  final bool canUndo;
  final bool canRedo;
  final bool canResetToAi;

  @override
  State<RadiographCard> createState() => _RadiographCardState();
}

class _RadiographCardState extends State<RadiographCard> {
  final _controller = TransformationController();
  final _focusNode = FocusNode();
  Size _viewport = Size.zero;
  int _retryCount = 0;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Zooms around the centre of the viewer, limited to 1x - 4x.
  void _zoom(double factor) {
    final current = _controller.value.getMaxScaleOnAxis();
    final next = (current * factor).clamp(1.0, 4.0);
    if (next == 1.0) return _resetView();

    final center = _viewport.center(Offset.zero);
    final scene = _controller.toScene(center);
    _controller.value = Matrix4.identity()
      ..setEntry(0, 0, next)
      ..setEntry(1, 1, next)
      ..setEntry(0, 3, center.dx - scene.dx * next)
      ..setEntry(1, 3, center.dy - scene.dy * next);
  }

  void _resetView() => _controller.value = Matrix4.identity();

  void _retryImage() => setState(() => _retryCount++);

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (widget.selectedLandmarkIndex == null || widget.onNudgeSelected == null) {
      return KeyEventResult.ignored;
    }
    final step = HardwareKeyboard.instance.isShiftPressed ? 0.015 : 0.005;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp) {
      widget.onNudgeSelected!(Offset(0, -step));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      widget.onNudgeSelected!(Offset(0, step));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      widget.onNudgeSelected!(Offset(-step, 0));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      widget.onNudgeSelected!(Offset(step, 0));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final bannerText = widget.isDemo
        ? 'Demo data: landmarks are sample positions. Click a dot and use arrow keys to nudge.'
        : widget.landmarks.isNotEmpty
            ? 'AI landmarks detected. Click a dot and use arrow keys to adjust it.'
            : 'Detection not connected yet. No landmarks were generated for this uploaded image.';

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppConstants.spacingMedium,
              runSpacing: AppConstants.spacingSmall,
              children: [
                Text(
                  'Radiograph',
                  style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy),
                ),
                Wrap(
                  spacing: AppConstants.spacingSmall,
                  runSpacing: AppConstants.spacingSmall,
                  children: [
                    CircleIconButton(
                      icon: Icons.undo,
                      tooltip: widget.canUndo ? 'Undo landmark change' : 'Nothing to undo',
                      onPressed: widget.canUndo ? widget.onUndo : null,
                    ),
                    CircleIconButton(
                      icon: Icons.redo,
                      tooltip: widget.canRedo ? 'Redo landmark change' : 'Nothing to redo',
                      onPressed: widget.canRedo ? widget.onRedo : null,
                    ),
                    Tooltip(
                      message: widget.canResetToAi
                          ? 'Reset landmarks to AI demo positions'
                          : 'No AI landmark edits to reset',
                      child: OutlinedButton.icon(
                        onPressed: widget.canResetToAi ? widget.onResetToAi : null,
                        icon: const Icon(Icons.restart_alt, size: 18),
                        label: const Text('Reset to AI'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.navy,
                          side: const BorderSide(color: AppColors.sidebarDivider),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                          ),
                        ),
                      ),
                    ),
                    CircleIconButton(
                      icon: Icons.zoom_in,
                      tooltip: 'Zoom in',
                      onPressed: () => _zoom(1.25),
                    ),
                    CircleIconButton(
                      icon: Icons.zoom_out,
                      tooltip: 'Zoom out',
                      onPressed: () => _zoom(0.8),
                    ),
                    CircleIconButton(
                      icon: Icons.refresh,
                      tooltip: 'Reset zoom',
                      onPressed: _resetView,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSmall),
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingSmall),
              decoration: BoxDecoration(
                color: AppColors.sidebarActive,
                borderRadius: BorderRadius.circular(AppConstants.cardRadius),
              ),
              child: Row(
                children: [
                  Icon(
                    widget.isDemo ? Icons.science_outlined : Icons.info_outline,
                    size: 18,
                    color: AppColors.brandBlue,
                  ),
                  const SizedBox(width: AppConstants.spacingSmall),
                  Expanded(
                    child: Text(
                      bannerText,
                      style: AppTextStyles.caption.copyWith(color: AppColors.navy),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spacingMedium),
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 1.25,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      _viewport = constraints.biggest;
                      return RadiotronViewer(
                        key: ValueKey(_retryCount),
                        controller: _controller,
                        imageProvider: widget.imageProvider,
                        landmarks: widget.landmarks,
                        selectedLandmarkIndex: widget.selectedLandmarkIndex,
                        onSelectLandmark: (index) {
                          _focusNode.requestFocus();
                          widget.onSelectLandmark?.call(index);
                        },
                        onRetry: _retryImage,
                      );
                    },
                  ),
                ),
                if (widget.isAnalyzing)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                      child: ColoredBox(
                        color: AppColors.surface.withValues(alpha: 0.9),
                        child: AnalysisLoadingView(
                          message: widget.isDemo
                              ? 'Running demo landmark detection (Demo data)...'
                              : 'Preparing radiograph...',
                        ),
                      ),
                    ),
                  ),
                if (widget.detectionError != null && !widget.isAnalyzing)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                      child: ColoredBox(
                        color: AppColors.surface.withValues(alpha: 0.92),
                        child: AnalysisErrorView(
                          message: widget.detectionError!,
                          onRetry: widget.onRetryDetection,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
