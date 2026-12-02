import 'package:flutter/material.dart';

import 'content.dart';
import 'game_state.dart';
import 'widgets.dart';

/// The strip at the top of every feature: which random group is being played, the feature's level
/// (one more for every group finished), how many of its 10 groups are done, the difficulty the
/// player chose for this character (Easy / Medium / Hard), and a "level up" notice when every
/// group of that difficulty is finished.
class GroupBanner extends StatelessWidget {
  final GameState game;
  final Subject subject;
  final int group;

  /// A short extra line, such as "Challenge 2 of 5".
  final String? note;

  /// False for features whose groups are not picked by difficulty (the stories).
  final bool tiers;
  const GroupBanner(
    this.game,
    this.subject,
    this.group, {
    super.key,
    this.note,
    this.tiers = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => _build(),
    );
  }

  Widget _build() {
    final name = Content.groupNames[group % Content.groups];
    final tier = game.tier;
    final done = game.tierDone(subject, tier);
    return Container(
      key: const ValueKey('group-banner'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                Content.groupEmojis[group % Content.groups],
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🎲 Group ${group + 1} of ${Content.groups} · $name',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: kInk,
                      ),
                    ),
                    if (note != null)
                      Text(
                        note!,
                        style: const TextStyle(fontSize: 12, color: kInk),
                      ),
                  ],
                ),
              ),
              Text(
                'Level ${game.topicLevel(subject)} · ${game.groupsDone(subject)}/${Content.groups} ⭐',
                style: const TextStyle(fontSize: 12, color: kInk),
              ),
            ],
          ),
          if (tiers) ...[
            const SizedBox(height: 6),
            Row(
              key: const ValueKey('tier-chips'),
              children: [
                for (var t = 0; t < 3; t++) ...[
                  if (t > 0) const SizedBox(width: 6),
                  Expanded(
                    child: MChip(
                      '${GameState.tierEmojis[t]} ${GameState.tierNames[t]} ${game.tierGroupsDone(subject, t)}/${game.tierGroups(t).length}',
                      bg: game.tier == t
                          ? kOrange.withValues(alpha: 0.45)
                          : const Color(0xFFF5F5F5),
                      onTap: () => game.setTier(t),
                    ),
                  ),
                ],
              ],
            ),
            if (done)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: tier < 2
                    ? Material(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          key: const ValueKey('level-up'),
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => game.setTier(tier + 1),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              '🎉 You finished every ${GameState.tierNames[tier]} group! '
                              'Tap here to level up to ${GameState.tierNames[tier + 1]} ➜',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: kInk,
                              ),
                            ),
                          ),
                        ),
                      )
                    : const Text(
                        '🏆 You finished every Hard group! Keep playing to win all the stars.',
                        key: ValueKey('all-done'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: kInk,
                        ),
                      ),
              ),
          ],
        ],
      ),
    );
  }
}
