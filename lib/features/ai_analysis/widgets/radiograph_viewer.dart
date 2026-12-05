import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'analysis_error_view.dart';
import 'analysis_loading_view.dart';
import 'landmark_dot.dart';

class RadiotronViewer extends StatelessWidget {
  const RadiotronViewer({
    super.key,
    required this.controller,
    required this.imageProvider,
    required this.landmarks,
    this.selectedLandmarkIndex,
    this.onSelectLandmark,
    this.onRetry,
  });

  final TransformationController controller;
  final ImageProvider imageProvider;
  final List<Offset> landmarks;
  final int? selectedLandmarkIndex;
  final ValueChanged<int>? onSelectLandmark;
  final VoidCallback? onRetry;

  static const _landmarkNames = [
    'A', 'ANS', 'Ar', 'B', 'Co', 'Gn', 'Go', 'LIA', 'LIT', 'LMT',
    'LPM', 'Li', 'Ls', 'Me', 'N', "N'", 'Or', 'PNS', 'Pn', 'Po',
    'Pog', "Pog'", 'R', 'S', 'Sn', 'UIA', 'UIT', 'UMT', 'UPM',
  ];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      child: ColoredBox(
        color: AppColors.navy,
        child: InteractiveViewer(
          transformationController: controller,
          minScale: 1,
          maxScale: 4,
          child: LayoutBuilder(
            builder: (context, box) => Stack(
              children: [
                Positioned.fill(
                  child: Image(
                    image: imageProvider,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const AnalysisLoadingView(
                        message: 'Loading radiograph...',
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: AppColors.sidebarHover,
                      child: AnalysisErrorView(
                        message: 'Image file not found',
                        onRetry: onRetry,
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < landmarks.length; i++) ...[
                  Positioned(
                    left: landmarks[i].dx * box.maxWidth - (LandmarkDot.size / 2 + 4),
                    top: landmarks[i].dy * box.maxHeight - (LandmarkDot.size / 2 + 4),
                    child: Transform.scale(
                      scale: 0.65,
                      child: LandmarkDot(
                        isSelected: i == selectedLandmarkIndex,
                        onTap: onSelectLandmark == null ? null : () => onSelectLandmark!(i),
                      ),
                    ),
                  ),
                  if (i < _landmarkNames.length)
                    Positioned(
                      left: landmarks[i].dx * box.maxWidth + 5,
                      top: landmarks[i].dy * box.maxHeight - 14,
                      child: IgnorePointer(
                        child: Text(
                          _landmarkNames[i],
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            shadows: [Shadow(color: Colors.black, blurRadius: 2)],
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
