import 'package:flutter/material.dart';
import '../theme.dart';

class SearchBarWidget extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  const SearchBarWidget({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = AppTheme.getBorderColor(context);
    final focusColor = isDark ? AppTheme.accentBlue : AppTheme.primaryBlue;
    final mutedIconColor = AppTheme.getTextSecondary(context);
    final fillColor = AppTheme.getMutedSurfaceColor(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, child) {
          return TextField(
            controller: controller,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: mutedIconColor,
                fontSize: 14,
              ),
              prefixIcon: Icon(Icons.search, color: mutedIconColor, size: 20),
              suffixIcon: value.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.cancel, color: mutedIconColor, size: 18),
                      tooltip: 'Очистить',
                      onPressed: () {
                        controller.clear();
                        onChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: fillColor,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppTheme.roundedMd,
                borderSide: BorderSide(color: borderColor, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppTheme.roundedMd,
                borderSide: BorderSide(color: focusColor, width: 1.5),
              ),
              border: OutlineInputBorder(
                borderRadius: AppTheme.roundedMd,
                borderSide: BorderSide(color: borderColor, width: 1),
              ),
            ),
            onChanged: onChanged,
          );
        },
      ),
    );
  }
}
