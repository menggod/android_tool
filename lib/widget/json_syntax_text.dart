import 'package:flutter/material.dart';

/// 带语法着色的 JSON 文本，支持选中复制与关键词高亮。
class JsonSyntaxText extends StatelessWidget {
  final String text;
  final double fontSize;

  /// 搜索关键词（大小写不敏感）；为空则不高亮
  final String highlight;

  /// 当前匹配项在本段文本中的起始偏移；-1 表示不高亮当前项
  final int currentMatchStart;

  const JsonSyntaxText(
    this.text, {
    Key? key,
    this.fontSize = 12,
    this.highlight = '',
    this.currentMatchStart = -1,
  }) : super(key: key);

  static const Color _keyColor = Color(0xFF0550AE);
  static const Color _stringColor = Color(0xFF0A7D32);
  static const Color _numberColor = Color(0xFF8250DF);
  static const Color _keywordColor = Color(0xFFCF222E);
  static const Color _punctuationColor = Color(0xFF6E7781);
  static const Color _defaultColor = Color(0xFF383838);

  static const Color _matchBackground = Color(0x66FFE082);
  static const Color _currentMatchBackground = Color(0xFFFFA726);

  static final RegExp _numberRe =
      RegExp(r'-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?');

  @override
  Widget build(BuildContext context) {
    final spans = _highlight(text);
    return SelectableText.rich(
      TextSpan(
        children: highlight.isEmpty ? spans : _applySearchHighlight(spans),
        style: TextStyle(
          fontSize: fontSize,
          height: 1.5,
          fontFamily: "Menlo",
          color: _defaultColor,
        ),
      ),
    );
  }

  /// 把搜索匹配范围叠加到语法着色后的 spans 上
  List<InlineSpan> _applySearchHighlight(List<InlineSpan> spans) {
    final query = highlight.toLowerCase();
    final lower = text.toLowerCase();
    final ranges = <TextRange>[];
    var idx = lower.indexOf(query);
    while (idx != -1) {
      ranges.add(TextRange(start: idx, end: idx + query.length));
      idx = lower.indexOf(query, idx + query.length);
    }
    if (ranges.isEmpty) {
      return spans;
    }

    final result = <InlineSpan>[];
    var offset = 0;
    for (final span in spans) {
      if (span is! TextSpan || span.text == null || span.text!.isEmpty) {
        result.add(span);
        continue;
      }
      final spanText = span.text!;
      final spanStart = offset;
      final spanEnd = offset + spanText.length;
      offset = spanEnd;

      var cursor = spanStart;
      for (final range in ranges) {
        if (range.end <= spanStart) {
          continue;
        }
        if (range.start >= spanEnd) {
          break;
        }
        final matchStart = range.start < spanStart ? spanStart : range.start;
        final matchEnd = range.end > spanEnd ? spanEnd : range.end;
        if (matchStart > cursor) {
          result.add(TextSpan(
            text: spanText.substring(cursor - spanStart, matchStart - spanStart),
            style: span.style,
          ));
        }
        final isCurrent = range.start == currentMatchStart;
        result.add(TextSpan(
          text: spanText.substring(matchStart - spanStart, matchEnd - spanStart),
          style: (span.style ?? const TextStyle()).copyWith(
            backgroundColor:
                isCurrent ? _currentMatchBackground : _matchBackground,
            color: isCurrent ? Colors.white : span.style?.color,
            fontWeight: isCurrent ? FontWeight.w700 : null,
          ),
        ));
        cursor = matchEnd;
      }
      if (cursor < spanEnd) {
        result.add(TextSpan(
          text: spanText.substring(cursor - spanStart),
          style: span.style,
        ));
      }
    }
    return result;
  }

  List<InlineSpan> _highlight(String text) {
    final spans = <InlineSpan>[];
    final buffer = StringBuffer();
    final length = text.length;
    var i = 0;

    void flush() {
      if (buffer.isEmpty) {
        return;
      }
      spans.add(TextSpan(text: buffer.toString()));
      buffer.clear();
    }

    while (i < length) {
      final ch = text[i];
      if (ch == '"') {
        var j = i + 1;
        var escaped = false;
        while (j < length) {
          final c = text[j];
          if (escaped) {
            escaped = false;
          } else if (c == r'\') {
            escaped = true;
          } else if (c == '"') {
            j++;
            break;
          }
          j++;
        }
        final token = text.substring(i, j);
        var k = j;
        while (k < length &&
            (text[k] == ' ' ||
                text[k] == '\t' ||
                text[k] == '\n' ||
                text[k] == '\r')) {
          k++;
        }
        final isKey = k < length && text[k] == ':';
        flush();
        spans.add(TextSpan(
          text: token,
          style: TextStyle(
            color: isKey ? _keyColor : _stringColor,
          ),
        ));
        i = j;
      } else if (ch == '-' || _isDigit(ch)) {
        final match = _numberRe.matchAsPrefix(text, i);
        if (match != null) {
          flush();
          spans.add(TextSpan(
            text: match.group(0),
            style: const TextStyle(color: _numberColor),
          ));
          i = match.end;
        } else {
          buffer.write(ch);
          i++;
        }
      } else if (text.startsWith('true', i) ||
          text.startsWith('false', i) ||
          text.startsWith('null', i)) {
        final word = text.startsWith('true', i)
            ? 'true'
            : text.startsWith('false', i)
                ? 'false'
                : 'null';
        flush();
        spans.add(TextSpan(
          text: word,
          style: const TextStyle(color: _keywordColor),
        ));
        i += word.length;
      } else if ('{}[],:'.contains(ch)) {
        flush();
        spans.add(TextSpan(
          text: ch,
          style: const TextStyle(color: _punctuationColor),
        ));
        i++;
      } else {
        buffer.write(ch);
        i++;
      }
    }
    flush();
    return spans;
  }

  bool _isDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }
}
