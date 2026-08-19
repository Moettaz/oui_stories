import 'package:flutter/material.dart';

/// A call-to-action attached to a [Story] or a single [StoryMedia] slide.
///
/// The package never navigates by itself. When the user taps the action
/// button, [StoryViewer.onAction] receives this object so the host app can
/// open an offer, category, web link, or any custom destination.
@immutable
class StoryAction {
  /// Creates a story CTA.
  ///
  /// [type] is a free-form string (`link`, `weblink`, `offre`, `categorie`,
  /// `partenaire`, …). [label] is shown on the button when set.
  const StoryAction({
    required this.type,
    this.label,
    this.url,
    this.relatedId,
    this.data,
  });

  /// Action kind as provided by the backend (`link`, `offre`, `categorie`, …).
  final String type;

  /// Optional button label. When null, [StoryStyle.actionLabels] is used.
  final String? label;

  /// Destination URL for `link` / `weblink` actions.
  final String? url;

  /// Related entity id (offer, category, partner, …).
  final String? relatedId;

  /// Extra payload copied from the backend (`action_data`, nested objects, …).
  final Map<String, dynamic>? data;

  /// True when this action can reasonably be shown as a button.
  bool get isVisible {
    final kind = type.toLowerCase();
    if (kind.isEmpty || kind == 'none') return false;
    if (kind == 'link' || kind == 'weblink') {
      return (url != null && url!.isNotEmpty) ||
          (relatedId != null && relatedId!.isNotEmpty);
    }
    return relatedId != null || (data != null && data!.isNotEmpty);
  }

  /// Lowercased [type] for switch statements.
  String get normalizedType => type.toLowerCase();

  /// Material icon that matches common action types.
  IconData get icon {
    switch (normalizedType) {
      case 'offre':
      case 'offer':
        return Icons.local_offer_outlined;
      case 'categorie':
      case 'category':
        return Icons.category_outlined;
      case 'link':
      case 'weblink':
        return Icons.link;
      case 'partenaire':
      case 'fournisseur':
      case 'partner':
        return Icons.business_outlined;
      default:
        return Icons.info_outline;
    }
  }

  /// Builds an action from a JSON map used by typical story APIs.
  factory StoryAction.fromMap(Map<String, dynamic> map) {
    final type = (map['action_type'] ?? map['type'] ?? '').toString();
    final relatedId = map['related_id']?.toString();
    final data = map['action_data'] is Map<dynamic, dynamic>
        ? Map<String, dynamic>.from(map['action_data'] as Map<dynamic, dynamic>)
        : <String, dynamic>{};

    String? url = map['link']?.toString() ??
        map['url']?.toString() ??
        data['link_url']?.toString();

    // Some backends store the weblink inside `related_id`.
    final kind = type.toLowerCase();
    if ((url == null || url.isEmpty) &&
        (kind == 'link' || kind == 'weblink') &&
        relatedId != null) {
      url = relatedId;
    }

    if (relatedId != null && data.isEmpty) {
      switch (kind) {
        case 'category':
        case 'categorie':
          data['categorie_id'] = relatedId;
          break;
        case 'fournisseur':
        case 'partenaire':
          data['partenaire_id'] = relatedId;
          break;
        case 'offre':
        case 'offer':
          data['offre_id'] = relatedId;
          break;
        case 'link':
        case 'weblink':
          data['link_url'] = url ?? relatedId;
          break;
        default:
          data['related_id'] = relatedId;
      }
    }

    return StoryAction(
      type: type,
      label: map['action_label']?.toString() ?? map['label']?.toString(),
      url: url,
      relatedId: relatedId,
      data: data.isEmpty ? null : data,
    );
  }

  /// Serializes this action back to a JSON-friendly map.
  Map<String, dynamic> toMap() {
    return {
      'action_type': type,
      'action_label': label,
      'link': url,
      'related_id': relatedId,
      'action_data': data,
    };
  }

  @override
  String toString() => 'StoryAction($type, url: $url, relatedId: $relatedId)';
}
