import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// A password entry field with a reveal toggle and an honest strength readout.
///
/// The strength bar is deliberately not a score out of five. What matters for a
/// PDF password is length — the format's own limit is 32 bytes and every reader
/// truncates there — so the meter measures the thing that actually helps and
/// says which thing that is, rather than demanding a symbol and a capital and
/// implying the result is secure.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.label,
    super.key,
    this.helper,
    this.errorText,
    this.showStrength = false,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;
  final String? errorText;

  /// True for the field that decides who can open the document.
  final bool showStrength;

  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _isHidden = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          controller: widget.controller,
          obscureText: _isHidden,
          autofocus: widget.autofocus,
          // 32 bytes is PDF's own limit for the classic security handler.
          // Letting someone type 40 characters and silently keeping 32 would
          // lock them out of their own document in another reader.
          inputFormatters: <TextInputFormatter>[
            LengthLimitingTextInputFormatter(32),
          ],
          decoration: InputDecoration(
            labelText: widget.label,
            helperText: widget.helper,
            helperMaxLines: 3,
            errorText: widget.errorText,
            prefixIcon: const Icon(Icons.key_rounded),
            suffixIcon: IconButton(
              tooltip: _isHidden ? 'Show' : 'Hide',
              icon: Icon(
                _isHidden
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
              ),
              onPressed: () => setState(() => _isHidden = !_isHidden),
            ),
          ),
          onChanged: (String value) {
            widget.onChanged?.call(value);
            if (widget.showStrength) setState(() {});
          },
        ),
        if (widget.showStrength) ...<Widget>[
          AppSpacing.vSm,
          _StrengthBar(password: widget.controller.text),
        ],
      ],
    );
  }
}

class _StrengthBar extends StatelessWidget {
  const _StrengthBar({required this.password});

  final String password;

  /// Length first, variety second. A twenty-character phrase beats "Xy7!" and
  /// the meter should not pretend otherwise.
  (double, String, Color) get _reading {
    final int length = password.length;
    if (length == 0) {
      return (0, 'Longer is stronger — aim for 12 or more', Colors.transparent);
    }
    if (length < 8) {
      return (0.25, 'Short enough to guess', AppColors.dangerDark);
    }
    if (length < 12) {
      return (
        0.55,
        'Reasonable — 12 or more would be better',
        AppColors.warningDark,
      );
    }
    final bool varied =
        RegExp('[a-z]').hasMatch(password) &&
        RegExp('[A-Z0-9]').hasMatch(password);
    return varied
        ? (1, 'Strong', AppColors.successDark)
        : (0.8, 'Good length — mixing cases would help', AppColors.successDark);
  }

  @override
  Widget build(BuildContext context) {
    final (double value, String label, Color colour) = _reading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ClipRRect(
          borderRadius: AppRadii.rPill,
          child: LinearProgressIndicator(
            value: value,
            minHeight: 4,
            backgroundColor: context.colors.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(colour),
          ),
        ),
        AppSpacing.vXs,
        Text(
          label,
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
