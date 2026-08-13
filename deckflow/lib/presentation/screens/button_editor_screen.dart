import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/routes/app_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/deck_button.dart';
import '../providers/buttons_provider.dart';
import '../widgets/animated_background.dart';
import '../widgets/app_button.dart';
import '../widgets/glass_card.dart';

const _availableIcons = [
  Icons.play_arrow_rounded,
  Icons.pause_rounded,
  Icons.skip_next_rounded,
  Icons.skip_previous_rounded,
  Icons.volume_up_rounded,
  Icons.volume_down_rounded,
  Icons.volume_off_rounded,
  Icons.screenshot_monitor_rounded,
  Icons.lock_rounded,
  Icons.monitor_heart_rounded,
  Icons.language_rounded,
  Icons.folder_rounded,
  Icons.settings_rounded,
  Icons.music_note_rounded,
  Icons.headphones_rounded,
  Icons.sports_esports_rounded,
  Icons.code_rounded,
  Icons.terminal_rounded,
  Icons.chat_rounded,
  Icons.video_call_rounded,
  Icons.mic_rounded,
  Icons.mic_off_rounded,
  Icons.camera_rounded,
  Icons.brush_rounded,
  Icons.calculate_rounded,
  Icons.timer_rounded,
  Icons.star_rounded,
  Icons.favorite_rounded,
  Icons.bolt_rounded,
  Icons.rocket_launch_rounded,
];

const _actionTypes = [
  ('open_app', 'Open App'),
  ('media_play_pause', 'Play/Pause'),
  ('media_next', 'Next Track'),
  ('media_previous', 'Previous Track'),
  ('volume_up', 'Volume Up'),
  ('volume_down', 'Volume Down'),
  ('volume_mute', 'Mute'),
  ('screenshot', 'Screenshot'),
  ('lock_pc', 'Lock PC'),
  ('shortcut', 'Keyboard Shortcut'),
  ('text_macro', 'Shortkey (Text Macro)'),
  ('open_settings', 'Open Settings'),
];

const _availableColors = [
  Color(0xFF6C5CE7),
  Color(0xFF00CEC9),
  Color(0xFF0984E3),
  Color(0xFFE17055),
  Color(0xFF00B894),
  Color(0xFFFDCB6E),
  Color(0xFFE84393),
  Color(0xFFFF6B6B),
  Color(0xFF636E72),
  Color(0xFFFFFFFF),
];

class ButtonEditorScreen extends ConsumerStatefulWidget {
  const ButtonEditorScreen({super.key, this.existingButton});

  final DeckButton? existingButton;

  @override
  ConsumerState<ButtonEditorScreen> createState() => _ButtonEditorScreenState();
}

class _ButtonEditorScreenState extends ConsumerState<ButtonEditorScreen> {
  late TextEditingController _labelController;
  late TextEditingController _payloadController;
  late IconData _selectedIcon;
  late Color _selectedColor;
  late String _selectedActionType;

  bool get _isEditing => widget.existingButton != null;

  @override
  void initState() {
    super.initState();
    final button = widget.existingButton;
    _labelController = TextEditingController(text: button?.label ?? '');
    _selectedIcon = button?.icon ?? Icons.bolt_rounded;
    _selectedColor = button?.color ?? const Color(0xFF6C5CE7);
    _selectedActionType = button?.action.type ?? 'open_app';
    final payload = button?.action.payload ?? {};
    _payloadController = TextEditingController(
      text: payload['app'] ?? payload['keys'] ?? payload['text'] ?? '',
    );
  }

  @override
  void dispose() {
    _labelController.dispose();
    _payloadController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_labelController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a label')));
      return;
    }

    final payloadText = _payloadController.text.trim();
    Map<String, dynamic> payload = {};
    if (_selectedActionType == 'open_app' && payloadText.isNotEmpty) {
      payload = {'app': payloadText};
    } else if (_selectedActionType == 'shortcut' && payloadText.isNotEmpty) {
      payload = {'keys': payloadText};
    } else if (_selectedActionType == 'text_macro' && payloadText.isNotEmpty) {
      payload = {'text': payloadText};
    }

    final button = DeckButton(
      id:
          widget.existingButton?.id ??
          'btn_${DateTime.now().millisecondsSinceEpoch}',
      label: _labelController.text.trim(),
      icon: _selectedIcon,
      color: _selectedColor,
      action: DeckAction(type: _selectedActionType, payload: payload),
    );

    if (_isEditing) {
      await ref.read(buttonsProvider.notifier).updateButton(button);
    } else {
      await ref.read(buttonsProvider.notifier).addButton(button);
    }

    if (mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(isWindowsDesktop ? AppRoutes.desktopDashboard : AppRoutes.deck);
      }
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        title: const Text(
          'Delete Button',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Delete "${widget.existingButton?.label}"?',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await ref
          .read(buttonsProvider.notifier)
          .deleteButton(widget.existingButton!.id);
      if (mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(isWindowsDesktop ? AppRoutes.desktopDashboard : AppRoutes.deck);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppTheme.spacingL),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(isWindowsDesktop ? AppRoutes.desktopDashboard : AppRoutes.deck);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.glassTint,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusSmall,
                          ),
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.textPrimary,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingM),
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit Button' : 'New Button',
                        style: AppTextStyles.headlineMedium,
                      ),
                    ),
                    if (_isEditing)
                      GestureDetector(
                        onTap: _delete,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.errorSubtle,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusSmall,
                            ),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.error,
                            size: 18,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.spacingL,
                    0,
                    AppTheme.spacingL,
                    AppTheme.spacingXL,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassCard(
                        child: Row(
                          children: [
                            Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    _selectedColor.withValues(alpha: 0.22),
                                    Colors.white.withValues(alpha: 0.04),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusMedium,
                                ),
                                border: Border.all(
                                  color: _selectedColor.withValues(alpha: 0.36),
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _selectedIcon,
                                    color: _selectedColor,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _labelController.text.isEmpty
                                        ? 'Label'
                                        : _labelController.text,
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppTheme.spacingL),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Preview',
                                    style: AppTextStyles.labelLarge,
                                  ),
                                  const SizedBox(height: AppTheme.spacingXS),
                                  Text(
                                    'Shape the icon, action, and accent before it appears on the live deck.',
                                    style: AppTextStyles.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingL),
                      _SectionLabel('Button Label'),
                      const SizedBox(height: AppTheme.spacingS),
                      _StyledTextField(
                        controller: _labelController,
                        hint: 'e.g. Spotify, Discord, Volume',
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppTheme.spacingL),
                      _SectionLabel('Action'),
                      const SizedBox(height: AppTheme.spacingS),
                      GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingM,
                          vertical: AppTheme.spacingXS,
                        ),
                        borderRadius: AppTheme.radiusMedium,
                        child: DropdownButton<String>(
                          value: _selectedActionType,
                          isExpanded: true,
                          dropdownColor: AppColors.surfaceElevated,
                          underline: const SizedBox(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          items: _actionTypes
                              .map(
                                (type) => DropdownMenuItem<String>(
                                  value: type.$1,
                                  child: Text(type.$2),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _selectedActionType = value!),
                        ),
                      ),
                      if (_selectedActionType == 'open_app' ||
                          _selectedActionType == 'shortcut' ||
                          _selectedActionType == 'text_macro') ...[
                        const SizedBox(height: AppTheme.spacingL),
                        _SectionLabel(
                          _selectedActionType == 'open_app'
                              ? 'App Name'
                              : _selectedActionType == 'text_macro'
                                  ? 'Text Phrase / Shortkey'
                                  : 'Shortcut Keys',
                        ),
                        const SizedBox(height: AppTheme.spacingS),
                        _StyledTextField(
                          controller: _payloadController,
                          hint: _selectedActionType == 'open_app'
                              ? 'spotify'
                              : _selectedActionType == 'text_macro'
                                  ? 'Hello world!'
                                  : 'ctrl+shift+esc',
                          maxLines: _selectedActionType == 'text_macro' ? 3 : 1,
                        ),
                      ],
                      const SizedBox(height: AppTheme.spacingL),
                      _SectionLabel('Icon'),
                      const SizedBox(height: AppTheme.spacingS),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 6,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                        itemCount: _availableIcons.length,
                        itemBuilder: (context, index) {
                          final icon = _availableIcons[index];
                          final selected = icon == _selectedIcon;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedIcon = icon),
                            child: Container(
                              decoration: BoxDecoration(
                                color: selected
                                    ? _selectedColor.withValues(alpha: 0.16)
                                    : AppColors.glassTint,
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusSmall,
                                ),
                                border: Border.all(
                                  color: selected
                                      ? _selectedColor
                                      : AppColors.glassBorder,
                                  width: selected ? 1.4 : 1,
                                ),
                              ),
                              child: Icon(
                                icon,
                                color: selected
                                    ? _selectedColor
                                    : AppColors.textSecondary,
                                size: 22,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppTheme.spacingL),
                      _SectionLabel('Color'),
                      const SizedBox(height: AppTheme.spacingS),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _availableColors.map((color) {
                          final selected = color == _selectedColor;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedColor = color),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? Colors.white
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                                boxShadow: selected
                                    ? [
                                        BoxShadow(
                                          color: color.withValues(alpha: 0.45),
                                          blurRadius: 12,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppTheme.spacingXL),
                      AppButton(
                        label: _isEditing ? 'Save Changes' : 'Add Button',
                        onTap: _save,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.caption.copyWith(
        color: AppColors.textTertiary,
        letterSpacing: 0.8,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _StyledTextField extends StatelessWidget {
  const _StyledTextField({
    required this.controller,
    required this.hint,
    this.onChanged,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(hintText: hint),
    );
  }
}
