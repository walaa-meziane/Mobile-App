import 'package:flutter/material.dart';
import '../core/constants/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String? status;
  final BadgeSize size;
  final bool showIcon;

  const StatusBadge({
    super.key,
    required this.status,
    this.size = BadgeSize.medium,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    final icon  = statusIcon(status);
    final label = status ?? 'Unknown';
    final cfg   = _config(size);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: cfg.hPad,
        vertical: cfg.vPad,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(cfg.radius),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(icon, color: color, size: cfg.iconSize),
            SizedBox(width: cfg.gap),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: cfg.fontSize,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  _Cfg _config(BadgeSize s) {
    switch (s) {
      case BadgeSize.small:
        return const _Cfg(8, 4, 8, 12, 11, 4);
      case BadgeSize.medium:
        return const _Cfg(12, 6, 12, 16, 13, 6);
      case BadgeSize.large:
        return const _Cfg(16, 10, 14, 20, 15, 8);
    }
  }
}

enum BadgeSize { small, medium, large }

class _Cfg {
  final double hPad, vPad, radius, iconSize, fontSize, gap;
  const _Cfg(this.hPad, this.vPad, this.radius,
      this.iconSize, this.fontSize, this.gap);
}