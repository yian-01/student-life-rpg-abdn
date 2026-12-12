import 'package:flutter/material.dart';

const profileAvatars = {
  'cat': '小猫',
  'fox': '狐狸',
  'rabbit': '兔子',
  'leaf': '绿叶',
  'star': '星星',
};

/// Existing account avatar IDs are preserved; render a clean text badge.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar(this.avatar, {super.key, this.size = 56});
  final String avatar;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mark =
        const {
          'cat': '猫',
          'fox': '狐',
          'rabbit': '兔',
          'leaf': '叶',
          'star': '星',
        }[avatar] ??
        '我';
    return Semantics(
      label: profileAvatars[avatar] ?? '头像',
      image: true,
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: theme.colorScheme.primaryContainer,
        foregroundColor: theme.colorScheme.onPrimaryContainer,
        child: Text(mark, style: TextStyle(fontSize: size * .4)),
      ),
    );
  }
}
