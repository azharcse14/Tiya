import 'dart:ui';

import 'package:flutter/semantics.dart';

/// A label for English text, so that a screen reader set to Bangla reads it
/// with an English voice. [prefix] stays in the app's language.
AttributedString englishLabel(String text, {String prefix = ''}) =>
    AttributedString(
      '$prefix$text',
      attributes: [
        if (text.isNotEmpty)
          LocaleStringAttribute(
            range: TextRange(
              start: prefix.length,
              end: prefix.length + text.length,
            ),
            locale: const Locale('en'),
          ),
      ],
    );
