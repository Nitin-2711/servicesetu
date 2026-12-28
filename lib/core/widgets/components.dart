import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/domain/models.dart';
import '../theme/design_tokens.dart';

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, this.subtitle, {this.action, super.key});
  final String title, subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppTokens.s24),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        if (constraints.maxWidth < 550) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              if (action != null) ...[
                const SizedBox(height: AppTokens.s16),
                action!,
              ],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: text),
            if (action != null) ...[
              const SizedBox(width: AppTokens.s16),
              action!,
            ],
          ],
        );
      },
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    required this.child,
    this.padding = 24,
    this.elevated = false,
    super.key,
  });
  final Widget child;
  final double padding;
  final bool elevated;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: elevated && dark
            ? AppTokens.darkElevated
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: theme.dividerColor),
        boxShadow: elevated
            ? AppTokens.shadowMd(dark: dark)
            : AppTokens.shadowSm(dark: dark),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: EdgeInsets.all(padding), child: child),
      ),
    );
  }
}

/// Selective frosted-glass container used ONLY for floating navigation,
/// command palette, and overlay action surfaces.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    this.borderRadius = AppTokens.radiusXl,
    this.blur = 14,
    this.useBlur = false,
    super.key,
  });
  final Widget child;
  final double borderRadius;
  final double blur;
  final bool useBlur;

  @override
  Widget build(BuildContext context) {
    final colors = context.ssColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = Container(
      decoration: BoxDecoration(
        color: useBlur
            ? colors.glassFill
            : colors.glassFill.withValues(alpha: dark ? 0.92 : 0.95),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: colors.glassBorder),
      ),
      child: child,
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: AppTokens.shadowMd(dark: dark),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: useBlur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: surface,
              )
            : surface,
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final JobStatus status;
  @override
  Widget build(BuildContext context) {
    final colors = context.ssColors;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = switch (status) {
      JobStatus.paid ||
      JobStatus.completed ||
      JobStatus.approved => colors.success,
      JobStatus.cancelled => theme.colorScheme.error,
      JobStatus.requested || JobStatus.quoted => colors.warning,
      _ => theme.colorScheme.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: dark ? 0.30 : 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedStatCard extends StatefulWidget {
  const AnimatedStatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.subtitle,
    this.accentColor,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? subtitle;
  final Color? accentColor;
  final VoidCallback? onTap;

  @override
  State<AnimatedStatCard> createState() => _AnimatedStatCardState();
}

class _AnimatedStatCardState extends State<AnimatedStatCard> {
  bool pressed = false;
  bool hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final color = widget.accentColor ?? theme.colorScheme.primary;

    return MouseRegion(
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: AnimatedScale(
        scale: pressed && !reduceMotion ? 0.97 : 1,
        duration: AppTokens.press,
        child: AnimatedContainer(
          duration: AppTokens.hover,
          decoration: BoxDecoration(
            color: dark ? AppTokens.darkSurface : AppTokens.lightSurface,
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            border: Border.all(
              color: hovered
                  ? color.withValues(alpha: 0.4)
                  : theme.dividerColor,
            ),
            boxShadow: AppTokens.shadowSm(dark: dark),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            child: InkWell(
              onTap: widget.onTap == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      widget.onTap!();
                    },
              onHighlightChanged: (v) => setState(() => pressed = v),
              borderRadius: BorderRadius.circular(AppTokens.radiusLg),
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: dark ? 0.16 : 0.10),
                            borderRadius: BorderRadius.circular(
                              AppTokens.radiusSm,
                            ),
                          ),
                          child: Icon(widget.icon, size: 17, color: color),
                        ),
                        const Spacer(),
                        if (widget.onTap != null)
                          Icon(
                            Icons.north_east,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.s12),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.value,
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.label,
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StackedAvatarGroup extends StatelessWidget {
  const StackedAvatarGroup({required this.names, this.size = 34, super.key});
  final List<String> names;
  final double size;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final visible = names.take(4).toList();
    final width = visible.isEmpty
        ? 0.0
        : size + (visible.length - 1) * (size * 0.68);
    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < visible.length; i++)
            Positioned(
              left: i * (size * 0.68),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: surface, width: 2),
                ),
                child: InitialAvatar(visible[i], size: size - 4),
              ),
            ),
        ],
      ),
    );
  }
}

class ServiceProgressTimeline extends StatelessWidget {
  const ServiceProgressTimeline({required this.status, super.key});
  final JobStatus status;

  static const _steps = [
    ('Requested', JobStatus.requested),
    ('Assigned', JobStatus.assigned),
    ('Quoted', JobStatus.quoted),
    ('In progress', JobStatus.inProgress),
    ('Done', JobStatus.completed),
    ('Paid', JobStatus.paid),
  ];

  int get _currentIndex {
    return switch (status) {
      JobStatus.requested => 0,
      JobStatus.confirmed => 0,
      JobStatus.assigned => 1,
      JobStatus.accepted => 1,
      JobStatus.inspecting => 2,
      JobStatus.quoted => 2,
      JobStatus.approved => 3,
      JobStatus.inProgress => 3,
      JobStatus.completed => 4,
      JobStatus.paid => 5,
      JobStatus.cancelled => -1,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.ssColors;
    final current = _currentIndex;
    if (current < 0) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < _steps.length; i++) ...[
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: AppTokens.fast,
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < current
                        ? colors.success
                        : i == current
                        ? theme.colorScheme.primary
                        : theme.dividerColor,
                  ),
                  child: i < current
                      ? const Icon(Icons.check, size: 11, color: Colors.white)
                      : i == current
                      ? Center(
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 4),
                Text(
                  _steps[i].$1,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: i == current
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: i <= current
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (i < _steps.length - 1)
              Container(
                width: 24,
                height: 2,
                margin: const EdgeInsets.only(bottom: 16),
                color: i < current ? colors.success : theme.dividerColor,
              ),
          ],
        ],
      ),
    );
  }
}

class AppSkeleton extends StatelessWidget {
  const AppSkeleton({this.height = 64, this.radius = 14, super.key});
  final double height, radius;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: dark ? AppTokens.darkElevated : AppTokens.lightElevated,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.title, this.message, {this.action, super.key});
  final String title, message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppTokens.s32),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: context.ssColors.lavenderSurface,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            ),
            child: Icon(
              Icons.inbox_outlined,
              size: 26,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: AppTokens.s16),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppTokens.s8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (action != null) ...[
            const SizedBox(height: AppTokens.s16),
            action!,
          ],
        ],
      ),
    ),
  );
}

class AppErrorState extends StatelessWidget {
  const AppErrorState(
    this.title,
    this.message, {
    required this.onRetry,
    super.key,
  });
  final String title, message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppTokens.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            size: 36,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: AppTokens.s12),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppTokens.s8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppTokens.s16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    ),
  );
}

void inform(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String text,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep unchanged'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    ) ??
    false;

class InitialAvatar extends StatelessWidget {
  const InitialAvatar(this.name, {super.key, this.size = 38});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((s) => s.isEmpty ? '' : s[0])
        .join()
        .toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: primary.withValues(alpha: 0.12),
        border: Border.all(color: primary.withValues(alpha: 0.22)),
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size / 3,
          fontWeight: FontWeight.w700,
          color: primary,
        ),
      ),
    );
  }
}
