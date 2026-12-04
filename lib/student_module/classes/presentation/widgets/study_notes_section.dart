import 'package:flutter/material.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/student_module/classes/models/lesson_model.dart';

import 'file_actions.dart';

BoxDecoration classCardDecoration() => BoxDecoration(
  color: AppPalette.authCardSurfaceColor,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(
    color: AppPalette.inputBorderColor.withValues(alpha: 0.7),
  ),
);

const _titleStyle = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w800,
  color: AppPalette.authTextPrimaryColor,
);

class TakeawaysCard extends StatelessWidget {
  const TakeawaysCard({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.primaryBlue.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Key Takeaways', style: _titleStyle),
          const SizedBox(height: 8),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '•  $item',
                style: const TextStyle(
                  fontSize: 15.5,
                  height: 1.35,
                  color: AppPalette.authTextPrimaryColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MaterialTile extends StatelessWidget {
  const MaterialTile({super.key, required this.material});

  final LessonMaterial material;

  IconData get _icon => switch (material.type) {
    'pdf' => Icons.picture_as_pdf_rounded,
    'doc' => Icons.description_rounded,
    'ppt' => Icons.slideshow_rounded,
    'xls' => Icons.table_chart_rounded,
    'text' => Icons.notes_rounded,
    _ => Icons.link_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final leading = Icon(_icon, color: AppPalette.primaryBlue, size: 34);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: classCardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: material.isText
            ? ExpansionTile(
                shape: const Border(),
                leading: leading,
                title: Text(material.title, style: _titleStyle),
                subtitle: const Text('Tap to read'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    material.content,
                    style: const TextStyle(
                      fontSize: 15.5,
                      height: 1.45,
                      color: AppPalette.authTextPrimaryColor,
                    ),
                  ),
                ],
              )
            : Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        leading,
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(material.title, style: _titleStyle),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => viewFile(context, material.url),
                          icon: const Icon(Icons.visibility_outlined),
                          label: Text(
                            material.type == 'pdf' ? 'View PDF' : 'View',
                          ),
                        ),
                        if (material.type != 'link')
                          TextButton.icon(
                            onPressed: () => downloadFile(
                              context,
                              source: material.url,
                              title: material.title,
                              type: material.type,
                            ),
                            icon: const Icon(Icons.download_rounded),
                            label: const Text('Download'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}