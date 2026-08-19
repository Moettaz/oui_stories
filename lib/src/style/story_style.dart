import 'package:flutter/material.dart';

/// Visual tokens for [StoryViewer], [StoryTray], and [StoryCircle].
///
/// Pass a custom instance to override colors, gradients, and CTA labels
/// without forking the package.
@immutable
class StoryStyle {
  /// Creates a style. All fields have Instagram-like defaults.
  const StoryStyle({
    this.backgroundColor = Colors.black,
    this.progressColor = Colors.white,
    this.progressBackgroundColor = const Color(0x55FFFFFF),
    this.titleStyle = const TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.bold,
    ),
    this.subtitleStyle = const TextStyle(
      color: Colors.white70,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    this.unseenGradient = const LinearGradient(
      colors: [
        Color.fromRGBO(186, 17, 252, 1),
        Color.fromRGBO(255, 33, 7, 1),
        Color.fromRGBO(252, 254, 30, 1),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    this.seenGradient = const LinearGradient(
      colors: [Colors.grey, Colors.grey],
    ),
    this.trayLabelStyle,
    this.actionButtonColor = Colors.white,
    this.actionForegroundColor = Colors.black,
    this.actionLabels = const {
      'offre': "Voir l'offre",
      'offer': "Voir l'offre",
      'categorie': 'Voir la catégorie',
      'category': 'Voir la catégorie',
      'link': 'Voir le lien',
      'weblink': 'Voir le lien',
      'partenaire': 'Voir le partenaire',
      'fournisseur': 'Voir le partenaire',
    },
    this.defaultActionLabel = 'Voir plus',
    this.retryLabel = 'Retry',
    this.unavailableLabel = 'Media unavailable',
  });

  /// Viewer scaffold color.
  final Color backgroundColor;

  /// Filled portion of the progress bars.
  final Color progressColor;

  /// Track color of the progress bars.
  final Color progressBackgroundColor;

  /// Story title in the viewer header.
  final TextStyle titleStyle;

  /// Optional subtitle under the title.
  final TextStyle subtitleStyle;

  /// Ring gradient for unseen stories.
  final Gradient unseenGradient;

  /// Ring gradient for already-seen stories.
  final Gradient seenGradient;

  /// Caption under a [StoryCircle]. Falls back to theme body text.
  final TextStyle? trayLabelStyle;

  /// CTA button background.
  final Color actionButtonColor;

  /// CTA button icon and label color.
  final Color actionForegroundColor;

  /// Per-action-type button labels. Keys are lowercased types.
  final Map<String, String> actionLabels;

  /// Fallback CTA label.
  final String defaultActionLabel;

  /// Retry button on the error screen.
  final String retryLabel;

  /// Message shown when media cannot be loaded.
  final String unavailableLabel;

  /// Resolves the CTA label for [actionType], then [customLabel].
  String actionLabel(String actionType, {String? customLabel}) {
    if (customLabel != null && customLabel.isNotEmpty) return customLabel;
    return actionLabels[actionType.toLowerCase()] ?? defaultActionLabel;
  }
}
