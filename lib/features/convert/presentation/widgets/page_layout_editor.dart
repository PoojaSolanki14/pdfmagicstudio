import 'package:flutter/material.dart';

import '../../../../core/extensions/build_context_x.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../pdf_operations/domain/page_layout.dart';
import 'choice_cards.dart';

/// Controls for how images become pages.
///
/// The options are shown in dependency order, and later ones disappear when
/// earlier ones make them meaningless — an orientation and a margin have no
/// meaning when the page *is* the image, and offering them greyed out would just
/// pose a question with no answer.
///
/// [PageLayout] itself owns the rules; this only edits it. That matters because
/// the same object drives the engine, so nothing here can define a layout the
/// output would not honour.
class PageLayoutEditor extends StatelessWidget {
  const PageLayoutEditor({
    required this.layout,
    required this.onChanged,
    super.key,
  });

  final PageLayout layout;
  final ValueChanged<PageLayout> onChanged;

  @override
  Widget build(BuildContext context) {
    final bool isFixed = layout.sizing.isFixed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Paper', style: context.texts.titleSmall),
        AppSpacing.vSm,
        ChoiceCardList<PageSizing>(
          selected: layout.sizing,
          onSelected: (PageSizing sizing) =>
              onChanged(layout.copyWith(sizing: sizing)),
          options: <ChoiceOption<PageSizing>>[
            const ChoiceOption<PageSizing>(
              value: PageSizing.fitToImage,
              label: 'Match the image',
              detail:
                  'Each page is exactly the shape of its picture. Nothing is '
                  'cropped and no blank paper is added — the right answer '
                  'unless the result has to print.',
            ),
            for (final PageSizing sizing in PageSizing.values)
              if (sizing.isFixed)
                ChoiceOption<PageSizing>(
                  value: sizing,
                  label: sizing.label,
                  badge:
                      '${sizing.points!.width.toStringAsFixed(0)} × '
                      '${sizing.points!.height.toStringAsFixed(0)}pt',
                  detail:
                      'A fixed page. Pictures that are not this shape are '
                      'fitted or filled according to the setting below.',
                ),
          ],
        ),

        if (isFixed) ...<Widget>[
          AppSpacing.vXl,
          Text('Orientation', style: context.texts.titleSmall),
          AppSpacing.vSm,
          ChoiceCardList<PageOrientationChoice>(
            isCompact: true,
            selected: layout.orientation,
            onSelected: (PageOrientationChoice orientation) =>
                onChanged(layout.copyWith(orientation: orientation)),
            options: <ChoiceOption<PageOrientationChoice>>[
              for (final PageOrientationChoice o
                  in PageOrientationChoice.values)
                ChoiceOption<PageOrientationChoice>(value: o, label: o.label),
            ],
          ),

          AppSpacing.vXl,
          Text('When the shapes differ', style: context.texts.titleSmall),
          AppSpacing.vSm,
          ChoiceCardList<ImageFit>(
            selected: layout.fit,
            onSelected: (ImageFit fit) => onChanged(layout.copyWith(fit: fit)),
            options: const <ChoiceOption<ImageFit>>[
              ChoiceOption<ImageFit>(
                value: ImageFit.contain,
                label: 'Fit the whole image',
                detail:
                    'Everything stays visible; the leftover paper is blank.',
              ),
              ChoiceOption<ImageFit>(
                value: ImageFit.cover,
                label: 'Fill the page',
                detail:
                    'No blank paper, and the edges that do not fit are cropped '
                    'off. Check the result if the edges matter.',
              ),
            ],
          ),

          AppSpacing.vXl,
          _MarginSlider(
            points: layout.marginPoints,
            onChanged: (double points) =>
                onChanged(layout.copyWith(marginPoints: points)),
          ),
        ],
      ],
    );
  }
}

class _MarginSlider extends StatelessWidget {
  const _MarginSlider({required this.points, required this.onChanged});

  final double points;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final String reading = points <= 0
        ? 'None'
        : '${points.toStringAsFixed(0)}pt';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text('Margin', style: context.texts.titleSmall)),
            Text(
              reading,
              style: context.texts.labelLarge?.copyWith(
                color: context.colors.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: points.clamp(0, 108),
          max: 108,
          divisions: 9,
          label: reading,
          onChanged: onChanged,
        ),
        Text(
          '72pt is one inch. A margin gives a printer something to grip and '
          'stops the image running off the edge of the sheet.',
          style: context.texts.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
