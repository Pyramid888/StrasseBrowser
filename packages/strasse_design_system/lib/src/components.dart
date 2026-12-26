import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'profile.dart';
import 'theme.dart';

enum StrasseSurfaceLevel { canvas, base, raised, sunken, overlay }

class StrasseSurface extends StatelessWidget {
  final Widget child;
  final StrasseSurfaceLevel level;
  final EdgeInsetsGeometry padding;
  final BorderRadiusGeometry? borderRadius;
  final Border? border;
  final bool clip;
  final double? elevation;
  final Color? color;

  const StrasseSurface({
    super.key,
    required this.child,
    this.level = StrasseSurfaceLevel.base,
    this.padding = EdgeInsets.zero,
    this.borderRadius,
    this.border,
    this.clip = false,
    this.elevation,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<StrasseDesignTheme>();
    final profile = tokens?.profile;
    final palette = tokens?.palette ?? Theme.of(context).colorScheme;
    final viewport = tokens?.viewport;
    final geometry = profile?.geometry;
    final treatment = viewport?.surfaceTreatment ?? SurfaceTreatment.solid;
    final radius = borderRadius ??
        BorderRadius.circular(viewport?.cardRadius ?? geometry?.radiusLarge ?? 18);
    final background = color ??
        switch (level) {
          StrasseSurfaceLevel.canvas => palette is DesignPalette
              ? palette.canvas
              : Theme.of(context).scaffoldBackgroundColor,
          StrasseSurfaceLevel.base => Theme.of(context).colorScheme.surface,
          StrasseSurfaceLevel.raised => palette is DesignPalette
              ? palette.surfaceRaised
              : Theme.of(context).colorScheme.surfaceContainerHigh,
          StrasseSurfaceLevel.sunken => palette is DesignPalette
              ? palette.surfaceSunken
              : Theme.of(context).colorScheme.surfaceContainerLow,
          StrasseSurfaceLevel.overlay => palette is DesignPalette
              ? palette.surfaceOverlay
              : Theme.of(context).colorScheme.surfaceContainerHighest,
        };
    final sigma = viewport?.blurSigma ?? 0;
    final opacity = viewport?.overlayOpacity ?? 1;
    final shadow = elevation ?? viewport?.panelElevation ?? 0;

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: background.withOpacity(
          treatment == SurfaceTreatment.translucent ||
                  treatment == SurfaceTreatment.acrylic ||
                  treatment == SurfaceTreatment.liquid
              ? opacity
              : 1,
        ),
        borderRadius: radius,
        border: border ??
            Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
              width: geometry?.borderHairline ?? 0.6,
            ),
        boxShadow: shadow <= 0
            ? const []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(
                    Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.07,
                  ),
                  blurRadius: shadow * 4,
                  offset: Offset(0, shadow),
                ),
              ],
        gradient: treatment == SurfaceTreatment.skeuomorphic
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(background, Colors.white, 0.18)!,
                  background,
                  Color.lerp(background, Colors.black, 0.045)!,
                ],
                stops: const [0, 0.45, 1],
              )
            : null,
      ),
      child: Padding(padding: padding, child: child),
    );

    if (clip) {
      surface = ClipRRect(borderRadius: radius, child: surface);
    }
    if ((treatment == SurfaceTreatment.acrylic ||
            treatment == SurfaceTreatment.liquid) &&
        sigma > 0) {
      surface = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: surface,
        ),
      );
    }
    return surface;
  }
}

class StrasseIconControl extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool selected;
  final double? size;
  final Color? color;
  final BoxConstraints? constraints;

  const StrasseIconControl({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.selected = false,
    this.size,
    this.color,
    this.constraints,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<StrasseDesignTheme>();
    final geometry = tokens?.profile.geometry;
    final viewport = tokens?.viewport;
    final radius = viewport?.actionButtonRadius ?? geometry?.radiusMedium ?? 12;
    final controlSize = size ?? viewport?.minimumTapTarget ?? 44;
    final palette = tokens?.palette;
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: selected
            ? (palette?.selection ?? theme.colorScheme.secondaryContainer)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: ConstrainedBox(
            constraints: constraints ??
                BoxConstraints(
                  minWidth: controlSize,
                  minHeight: controlSize,
                ),
            child: Center(
              child: Icon(
                icon,
                size: viewport?.toolbarIconSize ?? 20,
                color: color ??
                    (selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StrasseSearchField extends StatelessWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String hintText;
  final Widget? leading;
  final Widget? trailing;
  final bool autofocus;
  final bool readOnly;

  const StrasseSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.hintText = 'Search',
    this.leading,
    this.trailing,
    this.autofocus = false,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<StrasseDesignTheme>();
    final profile = tokens?.profile;
    final viewport = tokens?.viewport;
    final radius = viewport?.searchFieldRadius ?? profile?.geometry.radiusPill ?? 999;
    return SizedBox(
      height: viewport?.searchFieldHeight ?? 46,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        autofocus: autofocus,
        readOnly: readOnly,
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: leading ?? const Icon(Icons.search_rounded),
          suffixIcon: trailing,
          isDense: true,
          contentPadding: EdgeInsets.symmetric(
            horizontal: profile?.spacing.lg ?? 16,
            vertical: profile?.spacing.sm ?? 8,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.primary,
              width: profile?.geometry.focusRingWidth ?? 2,
            ),
          ),
        ),
      ),
    );
  }
}

class StrasseSectionHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const StrasseSectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(0, 18, 0, 10),
  });

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<StrasseDesignTheme>();
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: tokens?.profile.typography.strong,
                        color: colors.onSurface,
                      ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}


enum StrasseActionTone { primary, neutral, danger }

class StrasseActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final StrasseActionTone tone;
  final bool compact;
  final bool expanded;

  const StrasseActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = StrasseActionTone.primary,
    this.compact = false,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<StrasseDesignTheme>();
    final palette = tokens?.palette;
    final viewport = tokens?.viewport;
    final geometry = tokens?.profile.geometry;
    final radius = viewport?.actionButtonRadius ?? geometry?.radiusMedium ?? 12;
    final background = switch (tone) {
      StrasseActionTone.primary => palette?.accent ?? theme.colorScheme.primary,
      StrasseActionTone.neutral => palette?.selection ?? theme.colorScheme.secondaryContainer,
      StrasseActionTone.danger => palette?.danger ?? theme.colorScheme.error,
    };
    final foreground = tone == StrasseActionTone.neutral
        ? (palette?.text ?? theme.colorScheme.onSurface)
        : (palette?.onAccent ?? theme.colorScheme.onPrimary);
    final minimumHeight = compact
        ? (viewport?.controlHeight ?? 44) * 0.82
        : viewport?.controlHeight ?? 44;

    final button = Material(
      color: onPressed == null
          ? theme.colorScheme.onSurface.withOpacity(0.08)
          : background,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(radius),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: minimumHeight,
            minWidth: compact ? minimumHeight : 0,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : (tokens?.profile.spacing.lg ?? 16),
              vertical: compact ? 6 : (tokens?.profile.spacing.sm ?? 8),
            ),
            child: Row(
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: viewport?.toolbarIconSize ?? 18, color: foreground),
                  SizedBox(width: tokens?.profile.spacing.sm ?? 8),
                ],
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class StrasseMenuItem extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onPressed;
  final bool selected;
  final bool destructive;
  final EdgeInsetsGeometry? padding;

  const StrasseMenuItem({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onPressed,
    this.selected = false,
    this.destructive = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = theme.extension<StrasseDesignTheme>();
    final palette = tokens?.palette;
    final viewport = tokens?.viewport;
    final profile = tokens?.profile;
    final radius = viewport?.menuRadius ?? profile?.geometry.radiusMedium ?? 12;
    final textColor = destructive
        ? (palette?.danger ?? theme.colorScheme.error)
        : theme.colorScheme.onSurface;
    final content = Padding(
      padding: padding ??
          EdgeInsets.symmetric(
            horizontal: profile?.spacing.lg ?? 16,
            vertical: profile?.spacing.sm ?? 8,
          ),
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            SizedBox(width: profile?.spacing.md ?? 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: textColor,
                    fontWeight: selected
                        ? profile?.typography.strong
                        : profile?.typography.medium,
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: profile?.spacing.xxs ?? 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette?.textSecondary ?? theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: profile?.spacing.sm ?? 8),
            trailing!,
          ],
        ],
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: viewport?.menuItemHeight ?? viewport?.listRowHeight ?? 44,
      ),
      child: Material(
        color: selected
            ? (palette?.selection ?? theme.colorScheme.secondaryContainer)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(radius),
          child: content,
        ),
      ),
    );
  }
}


class StrasseAnimatedSwitcher extends StatelessWidget {
  final Widget child;
  final Duration? duration;
  final Curve? curve;
  final Curve? reverseCurve;
  final TransitionBuilder? transitionBuilder;
  final LayoutBuilder? layoutBuilder;

  const StrasseAnimatedSwitcher({
    super.key,
    required this.child,
    this.duration,
    this.curve,
    this.reverseCurve,
    this.transitionBuilder,
    this.layoutBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final motion = Theme.of(context)
        .extension<StrasseDesignTheme>()
        ?.profile
        .motion;
    return AnimatedSwitcher(
      duration: duration ?? motion?.standard ?? const Duration(milliseconds: 190),
      switchInCurve: curve ?? motion?.emphasizedCurve ?? Curves.easeOutCubic,
      switchOutCurve: reverseCurve ?? motion?.standardCurve ?? Curves.easeOutCubic,
      transitionBuilder: transitionBuilder ?? _fadeScale,
      layoutBuilder: layoutBuilder ?? AnimatedSwitcher.defaultLayoutBuilder,
      child: child,
    );
  }

  static Widget _fadeScale(Widget child, Animation<double> animation) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
        child: child,
      ),
    );
  }
}

class StrasseMotion {
  const StrasseMotion._();

  static Duration durationOf(
    BuildContext context, {
    String phase = 'standard',
  }) {
    final motion = Theme.of(context)
        .extension<StrasseDesignTheme>()
        ?.profile
        .motion;
    return switch (phase) {
      'fast' => motion?.fast ?? const Duration(milliseconds: 110),
      'emphasized' => motion?.emphasized ?? const Duration(milliseconds: 320),
      _ => motion?.standard ?? const Duration(milliseconds: 190),
    };
  }

  static Curve curveOf(
    BuildContext context, {
    bool emphasized = false,
  }) {
    final motion = Theme.of(context)
        .extension<StrasseDesignTheme>()
        ?.profile
        .motion;
    return emphasized
        ? motion?.emphasizedCurve ?? Curves.easeInOutCubic
        : motion?.standardCurve ?? Curves.easeOutCubic;
  }
}
