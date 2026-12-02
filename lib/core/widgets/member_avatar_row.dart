import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';

class _AvatarColorPair {
  const _AvatarColorPair(this.background, this.foreground);

  final Color background;
  final Color foreground;
}

const List<_AvatarColorPair> _warmPeachPalette = [
  _AvatarColorPair(Color(0xFFFFD6C9), Color(0xFF7C2D12)), // Soft Peach
  _AvatarColorPair(Color(0xFFFF9B82), Color(0xFF431407)), // Peach Pop
  _AvatarColorPair(Color(0xFFFDBA74), Color(0xFF431407)), // Warm Tangerine
  _AvatarColorPair(Color(0xFFF5E6D3), Color(0xFF44403C)), // Warm Sand
  _AvatarColorPair(Color(0xFFFF7A59), Colors.white),      // Coral Peach
  _AvatarColorPair(Color(0xFFFED7AA), Color(0xFF7C2D12)), // Apricot Cream
  _AvatarColorPair(Color(0xFFE7E5E4), Color(0xFF292524)), // Warm Stone
];

/// Computes compact initials from [name]:
/// - Multi-word: first character of first and last words (e.g. "Alice Morgan" -> "AM")
/// - Single-word: first one or two characters (e.g. "Alex" -> "AL", "R" -> "R")
/// - Empty/null: "?"
String extractMemberInitials(String? name) {
  final cleaned = name?.trim() ?? '';
  if (cleaned.isEmpty) return '?';
  final words =
      cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  if (words.length >= 2) {
    final first = words.first.characters.first;
    final last = words.last.characters.first;
    return '$first$last'.toUpperCase();
  }
  final single = words.first.characters.toList();
  if (single.length >= 2) {
    return '${single[0]}${single[1]}'.toUpperCase();
  }
  return single.first.toUpperCase();
}

class MemberAvatarCircle extends StatelessWidget {
  const MemberAvatarCircle({
    super.key,
    required this.user,
    this.colorIndex = 0,
    this.size = 22,
  });

  final UserSummaryModel user;
  final int colorIndex;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palettePair =
        _warmPeachPalette[colorIndex.abs() % _warmPeachPalette.length];
    final borderColor = isDark ? AppColors.cardDark : Colors.white;
    final url = user.profileImage?.trim();
    final hasImage = url != null && url.isNotEmpty;
    final initials = extractMemberInitials(user.name);

    return Tooltip(
      message: user.name.trim().isNotEmpty ? user.name : 'Member',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: palettePair.background,
          border: Border.all(color: borderColor, width: 1.5),
          image: hasImage
              ? DecorationImage(
                  image: CachedNetworkImageProvider(url),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: hasImage
            ? null
            : Text(
                initials,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palettePair.foreground,
                  fontSize: size * 0.40,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                ),
              ),
      ),
    );
  }
}

class MemberAvatarRow extends StatelessWidget {
  const MemberAvatarRow({
    super.key,
    required this.members,
    this.maxTotalCircles = 5,
    this.avatarSize = 22,
    this.spacing = 4,
    this.colorSeed = 0,
  });

  final List<UserSummaryModel> members;
  final int maxTotalCircles;
  final double avatarSize;
  final double spacing;
  final int colorSeed;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasOverflow = members.length > maxTotalCircles;
    final visibleCount =
        hasOverflow ? (maxTotalCircles - 1).clamp(1, members.length) : members.length;
    final remaining = members.length - visibleCount;
    final visibleMembers = members.take(visibleCount).toList();

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < visibleMembers.length; i++)
          MemberAvatarCircle(
            user: visibleMembers[i],
            colorIndex: colorSeed + i,
            size: avatarSize,
          ),
        if (hasOverflow)
          Container(
            width: avatarSize,
            height: avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark ? AppColors.primary : AppColors.peachPopLight,
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.peachPopBorder,
                width: 1.2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              '+$remaining',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? AppColors.bg : AppColors.peachPop,
                fontSize: avatarSize * 0.38,
                fontWeight: FontWeight.w700,
                height: 1.0,
              ),
            ),
          ),
      ],
    );
  }
}
