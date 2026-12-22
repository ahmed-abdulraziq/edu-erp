import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';

/// رمز من 6 أرقام بست خانات كما في لوحة الشاشات. تحتها حقل واحد حقيقي: يعمل معه الملء التلقائي
/// من الرسالة واللصق وقارئ الشاشة، ويقبل الأرقام العربية فيحوّلها.
class OtpInput extends StatefulWidget {
  const OtpInput({super.key, required this.controller, required this.label, this.onChanged, this.autofocus = true});

  static const length = 6;

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _focus = FocusNode();

  static final _digits = TextInputFormatter.withFunction((oldValue, newValue) {
    final text = newValue.text
        .replaceAllMapped(RegExp('[\u0660-\u0669\u06F0-\u06F9]'), (m) {
          final unit = m[0]!.codeUnitAt(0);
          return String.fromCharCode(0x30 + unit - (unit >= 0x06F0 ? 0x06F0 : 0x0660));
        })
        .replaceAll(RegExp(r'\D'), '');
    final capped = text.length > OtpInput.length ? text.substring(0, OtpInput.length) : text;
    return TextEditingValue(
      text: capped,
      selection: TextSelection.collapsed(offset: capped.length),
    );
  });

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refresh);
    widget.controller.addListener(_refresh);
  }

  @override
  void didUpdateWidget(OtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: EduSize.otpCell,
        child: Stack(
          children: [
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < OtpInput.length; i++) ...[
                    if (i > 0) const SizedBox(width: EduSpace.sm),
                    _Cell(
                      digit: i < text.length ? text[i] : '',
                      active: _focus.hasFocus && i == text.length.clamp(0, 5),
                    ),
                  ],
                ],
              ),
            ),
            Positioned.fill(
              child: Semantics(
                label: widget.label,
                child: TextField(
                  key: const Key('otp-field'),
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [_digits],
                  onChanged: widget.onChanged,
                  showCursor: false,
                  enableInteractiveSelection: false,
                  style: const TextStyle(color: Colors.transparent, fontSize: 1),
                  // كل الحدود صراحة: collapsed وحده يترك حد التركيز من السمة ظاهرًا فوق الخانات
                  decoration: const InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    counterText: '',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.digit, required this.active});
  final String digit;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    width: EduSize.control,
    height: EduSize.otpCell,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: EduColors.surface,
      borderRadius: BorderRadius.circular(EduRadius.md),
      border: Border.all(color: active ? EduColors.primary : EduColors.borderStrong, width: active ? 2 : 1.5),
    ),
    child: Text(
      digit,
      style: const TextStyle(fontSize: 22, fontWeight: EduFont.semibold, color: EduColors.text),
    ),
  );
}
