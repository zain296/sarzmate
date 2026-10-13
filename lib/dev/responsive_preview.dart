import 'package:flutter/material.dart';
import '../app/responsive/board_size.dart';
import '../app/responsive/content_width.dart';
import '../app/responsive/size_class.dart';
import '../app/theme/app_colors.dart';

class ResponsivePreview extends StatelessWidget {
  final bool isDark;
  final ValueChanged<bool> onToggle;

  const ResponsivePreview({
    super.key,
    required this.isDark,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Responsive preview')),
      body: ContentWidth(
        maxWidth: 700,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${context.screenWidth.round()} dp wide',
                  style: text.headlineMedium),
              const SizedBox(height: 8),
              Text('Size class: ${context.sizeClass.name}',
                  style: text.titleLarge),
              SwitchListTile(
                title: const Text('Dark mode'),
                value: isDark,
                onChanged: onToggle,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: BoardArea(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.boardDark,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text('Square board area',
                        style: text.titleMedium?.copyWith(color: Colors.white)),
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