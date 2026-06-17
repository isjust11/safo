import 'package:flutter/material.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/ui/theme/app_colors.dart';

class PinInputWidget extends StatefulWidget {
  const PinInputWidget({
    super.key,
    required this.onCompleted,
    this.obscure = true,
    this.enabled = true,
  });

  final ValueChanged<String> onCompleted;
  final bool obscure;
  final bool enabled;

  @override
  State<PinInputWidget> createState() => _PinInputWidgetState();
}

class _PinInputWidgetState extends State<PinInputWidget> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _focusNode.requestFocus(),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(AppConstants.pinLength, (index) {
              final filled = index < _controller.text.length;
              return Container(
                width: 16,
                height: 16,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? AppColors.primary : AppColors.muted.withValues(alpha: 0.3),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 1,
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                maxLength: AppConstants.pinLength,
                obscureText: widget.obscure,
                autofocus: true,
                onChanged: (value) {
                  setState(() {});
                  if (value.length == AppConstants.pinLength) {
                    widget.onCompleted(value);
                    _controller.clear();
                    setState(() {});
                  }
                },
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
