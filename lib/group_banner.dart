import 'package:flutter/material.dart';

import 'content.dart';
import 'game_state.dart';
import 'widgets.dart';

/// The strip at the top of every feature: which random group is being played, the feature's level
/// (one more for every group finished) and how many of its 10 groups are done.
class GroupBanner extends StatelessWidget {
  final GameState game;
  final Subject subject;
  final int group;

  /// A short extra line, such as "Challenge 2 of 5".
  final String? note;
  const GroupBanner(this.game, this.subject, this.group, {super.key, this.note});

  @override
  Widget build(BuildContext context) {
    final name = Content.groupNames[group % Content.groups];
    return Container(
      key: const ValueKey('group-banner'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Text(Content.groupEmojis[group % Content.groups], style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('🎲 Group ${group + 1} of ${Content.groups} · $name',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: kInk)),
            if (note != null) Text(note!, style: const TextStyle(fontSize: 12, color: kInk)),
          ]),
        ),
        Text('Level ${game.topicLevel(subject)} · ${game.groupsDone(subject)}/${Content.groups} ⭐',
            style: const TextStyle(fontSize: 12, color: kInk)),
      ]),
    );
  }
}
