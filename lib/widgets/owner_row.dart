import 'package:flutter/material.dart';

/// One owner in an admin list: initial, name, a detail line, a coloured
/// status word, and actions on the right. Rows sit together in [OwnerList].
class OwnerRow extends StatelessWidget {
  final String name;
  final String detail;
  final String status;
  final Color statusColor;
  final Widget? trailing;

  const OwnerRow({
    super.key,
    required this.name,
    required this.detail,
    required this.status,
    required this.statusColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFFEFF3F8),
            child: Text(initial, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF334155))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Color(0xFF1A1A1A))),
                const SizedBox(height: 2),
                Text(detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF607D8B))),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(width: 7, height: 7, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: statusColor)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// A summary line above a single bordered list of [OwnerRow]s.
class OwnerList extends StatelessWidget {
  final String summary;
  final List<Widget> rows;
  const OwnerList({super.key, required this.summary, required this.rows});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
          child: Text(summary, style: const TextStyle(color: Color(0xFF607D8B))),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EDF2)),
          ),
          child: Column(
            children: [
              for (final (i, r) in rows.indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 70),
                r,
              ],
            ],
          ),
        ),
      ],
    );
  }
}
