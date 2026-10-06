import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';

/// Asks for a document's open password.
///
/// Lives here rather than in the security feature because the *picker* needs
/// it: any tool can be pointed at an encrypted document, and "that file could
/// not be read" is a poor answer to a user who knows the password perfectly
/// well. Putting the prompt next to the picker means one dialog serves every
/// tool instead of only the ones in the phase that introduced it.
class PasswordPrompt extends StatefulWidget {
  const PasswordPrompt({
    required this.documentName,
    super.key,
    this.wasWrong = false,
  });

  final String documentName;

  /// Set on a retry, so the second attempt says why there is a second attempt.
  final bool wasWrong;

  /// Returns the password typed, or null when the user backs out.
  static Future<String?> ask(
    BuildContext context, {
    required String documentName,
    bool wasWrong = false,
  }) => showDialog<String>(
    context: context,
    builder: (BuildContext _) =>
        PasswordPrompt(documentName: documentName, wasWrong: wasWrong),
  );

  @override
  State<PasswordPrompt> createState() => _PasswordPromptState();
}

class _PasswordPromptState extends State<PasswordPrompt> {
  final TextEditingController _controller = TextEditingController();
  bool _isHidden = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final String password = _controller.text;
    if (password.isEmpty) return;
    Navigator.of(context).pop(password);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: Icon(Icons.lock_rounded, color: context.colors.primary),
      title: const Text('Password required'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.wasWrong
                ? 'That password did not open ${widget.documentName}. '
                      'Try again.'
                : '${widget.documentName} is protected. Enter its password to '
                      'continue.',
            style: context.texts.bodyMedium,
          ),
          AppSpacing.vXl,
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: _isHidden,
            // The password never leaves the device and is not stored, so there
            // is nothing for a manager to fill or save.
            autofillHints: const <String>[],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              errorText: widget.wasWrong ? 'Incorrect password' : null,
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
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Unlock')),
      ],
    );
  }
}
