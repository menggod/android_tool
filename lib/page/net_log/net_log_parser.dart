import 'dart:convert';

/// 一条从 logcat 解析出来的网络请求记录。
class NetLogRecord {
  final int id;
  final int at;
  final String time;
  final String method;
  final String url;
  final String path;
  final String biz;
  final String req;
  final String resp;
  final bool respTruncated;
  final bool repaired;
  final dynamic code;
  final String message;

  /// ok / error / unknown
  final String status;
  final int size;

  NetLogRecord({
    required this.id,
    required this.at,
    required this.time,
    required this.method,
    required this.url,
    required this.path,
    required this.biz,
    required this.req,
    required this.resp,
    required this.respTruncated,
    required this.repaired,
    required this.code,
    required this.message,
    required this.status,
    required this.size,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'time': time,
      'method': method,
      'url': url,
      'path': path,
      'biz': biz,
      'req': req,
      'resp': resp,
      'respTruncated': respTruncated,
      'repaired': repaired,
      'code': code,
      'msg': message,
      'status': status,
      'size': size,
    };
  }
}

final RegExp _separator = RegExp(r'^-{5,}$');

/// 取 URL 的 path 部分，解析失败时返回原值。
String safePathOf(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.path.isEmpty) {
    return url;
  }
  return uri.path;
}

/// 去掉 JSON 字符串字面量内部的裸换行。
///
/// logcat 单条日志有长度上限，超长响应会被硬切，切开处会插入换行，
/// 导致本应连续的字符串出现非法换行。
String repairJsonStringBreaks(String text) {
  final out = StringBuffer();
  var inString = false;
  var escaped = false;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (inString) {
      if (escaped) {
        out.write(ch);
        escaped = false;
        continue;
      }
      if (ch == r'\') {
        out.write(ch);
        escaped = true;
        continue;
      }
      if (ch == '"') {
        inString = false;
        out.write(ch);
        continue;
      }
      if (ch == '\n' || ch == '\r') {
        continue;
      }
      out.write(ch);
      continue;
    }
    if (ch == '"') {
      inString = true;
    }
    out.write(ch);
  }
  return out.toString();
}

/// 格式化 JSON 文本。
///
/// 依次尝试：
/// 1. 直接解析；解析结果是二次转义的 JSON 字符串时再解一层；
/// 2. 去掉被截断字符串里的裸换行后再解析（logcat 超长截断）；
/// 3. 仍失败（如 JSON 本身被截断不完整）时，按括号做结构化缩进兜底。
String prettyJson(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return "";
  }
  final suffix = RegExp(r'\n?…（已截断，原始 \d+ 字符）$');
  final candidate = trimmed.replaceFirst(suffix, '');
  final direct = _tryPretty(candidate);
  if (direct != null) {
    return direct;
  }
  final fixed = repairJsonStringBreaks(candidate);
  if (fixed != candidate) {
    final repaired = _tryPretty(fixed);
    if (repaired != null) {
      return repaired;
    }
  }
  // 只有看起来像 JSON 对象/数组时才做结构缩进，其它文本原样返回
  if (candidate.startsWith('{') || candidate.startsWith('[')) {
    return _formatLooseJson(candidate);
  }
  return text;
}

String? _tryPretty(String text) {
  dynamic decoded;
  try {
    decoded = jsonDecode(text);
  } catch (_) {
    return null;
  }
  if (decoded is String) {
    final inner = decoded.trim();
    if (inner.startsWith('{') || inner.startsWith('[')) {
      try {
        decoded = jsonDecode(inner);
      } catch (_) {
        return decoded;
      }
    }
  }
  if (decoded is Map || decoded is List) {
    return const JsonEncoder.withIndent('  ').convert(decoded);
  }
  return text;
}

/// 对不完整/非法的 JSON 按结构符号做缩进，尽量可读。
String _formatLooseJson(String text) {
  final out = StringBuffer();
  var indent = 0;
  var inString = false;
  var escaped = false;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (inString) {
      out.write(ch);
      if (escaped) {
        escaped = false;
      } else if (ch == r'\') {
        escaped = true;
      } else if (ch == '"') {
        inString = false;
      }
      continue;
    }
    if (ch == '"') {
      inString = true;
      out.write(ch);
    } else if (ch == '{' || ch == '[') {
      out.write(ch);
      indent++;
      out.write("\n${'  ' * indent}");
    } else if (ch == '}' || ch == ']') {
      if (indent > 0) {
        indent--;
      }
      out.write("\n${'  ' * indent}$ch");
    } else if (ch == ',') {
      out.write(ch);
      out.write("\n${'  ' * indent}");
    } else if (ch == ':') {
      out.write(": ");
    } else if (ch == '\n' || ch == '\r' || ch == ' ' || ch == '\t') {
      // 结构缩进会重新插入空白，忽略原文中的空白
    } else {
      out.write(ch);
    }
  }
  return out.toString().trim();
}

class _CurrentRecord {
  final int at;
  final String time;
  String method = '';
  String url = '';
  final List<String> biz = [];
  final List<String> req = [];
  final List<String> resp = [];

  _CurrentRecord(this.at, this.time);
}

class _LimitedText {
  final String text;
  final bool truncated;

  _LimitedText(this.text, this.truncated);
}

/// 解析项目网络库打印的结构化请求日志块：
///
/// ```
/// 请求日志
/// ----------------------------
/// 接口地址：[POST] https://...
/// ----------------------------
/// 业务参数:
/// { ... }
/// ...
/// ```
///
/// 兼容不同设备/版本的 logcat 行格式：
///   标准: 11-25 15:25:20.659 19007 21800 D CommonApiHelper: msg
///   华为/brief: 11-25 15:51:51.001 D/CommonApiHelper(28170): msg
class NetLogParser {
  final String tag;
  final void Function(NetLogRecord) onRecord;
  final int maxBodySize;

  static final RegExp _afterTagRe = RegExp(r'^(?:\(\d+\))?:\s?([\s\S]*)$');
  static final RegExp _timeRe =
      RegExp(r'\b(\d{2}:\d{2}:\d{2}\.\d{3})\b');
  static final RegExp _urlRe = RegExp(r'\[([A-Z]+)\]\s*(\S+)');

  int _sequence = 0;

  _CurrentRecord? _current;
  String? _section;
  bool _sectionStarted = false;
  int _depth = 0;
  bool _inString = false;
  bool _escaped = false;
  int _lastFeedAt = 0;

  NetLogParser(this.tag, this.onRecord, {this.maxBodySize = 262144});

  void reset() {
    _current = null;
    _section = null;
    _sectionStarted = false;
    _lastFeedAt = 0;
  }

  void feed(String line) {
    final idx = line.indexOf(tag);
    if (idx < 0 || idx > 60) {
      return;
    }
    final after = line.substring(idx + tag.length);
    final m = _afterTagRe.firstMatch(after);
    if (m == null) {
      return;
    }
    _lastFeedAt = DateTime.now().millisecondsSinceEpoch;
    final timeMatch = _timeRe.firstMatch(
      line.substring(0, line.length < 40 ? line.length : 40),
    );
    final time = timeMatch?.group(1) ?? '';
    final message = m.group(1) ?? '';

    if (message.trim() == '请求日志') {
      finish();
      _current = _CurrentRecord(DateTime.now().millisecondsSinceEpoch, time);
      _section = null;
      _sectionStarted = false;
      return;
    }
    if (_current == null) {
      return;
    }

    // 新请求已经发出，说明上一条的响应体已经打印完毕
    if (message.startsWith('sendRequest:')) {
      finish();
      return;
    }

    if (message.startsWith('接口地址')) {
      final mm = _urlRe.firstMatch(message);
      if (mm != null) {
        _current!.method = mm.group(1) ?? '';
        _current!.url = mm.group(2) ?? '';
      }
      return;
    }
    if (message.startsWith('业务参数')) {
      _section = 'biz';
      _sectionStarted = false;
      return;
    }
    if (message.startsWith('请求参数')) {
      _section = 'req';
      _sectionStarted = false;
      return;
    }
    if (message.startsWith('响应数据')) {
      _section = 'resp';
      _sectionStarted = false;
      _depth = 0;
      _inString = false;
      _escaped = false;
      return;
    }
    if (_separator.hasMatch(message.trim())) {
      return;
    }
    if (_section != null) {
      final trimmed = message.trim();
      // 段落首个非空行必须是 JSON 起始符，否则整段作废（避免混入其它日志）
      if (trimmed.isNotEmpty && !_sectionStarted) {
        if (trimmed[0] != '{' && trimmed[0] != '[') {
          _section = null;
          return;
        }
        _sectionStarted = true;
      }
      _appendToSection(_section!, message);
      if (_section == 'resp' && _sectionStarted) {
        _trackDepth(message);
        if (_depth <= 0) {
          // 响应 JSON 已闭合，立刻产出，不必等空闲超时
          finish();
        }
      }
    }
  }

  void _appendToSection(String section, String message) {
    switch (section) {
      case 'biz':
        _current!.biz.add(message);
        break;
      case 'req':
        _current!.req.add(message);
        break;
      case 'resp':
        _current!.resp.add(message);
        break;
    }
  }

  /// 跟踪 JSON 括号深度，忽略字符串内部的括号。
  void _trackDepth(String line) {
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (_inString) {
        if (_escaped) {
          _escaped = false;
          continue;
        }
        if (ch == r'\') {
          _escaped = true;
          continue;
        }
        if (ch == '"') {
          _inString = false;
        }
        continue;
      }
      if (ch == '"') {
        _inString = true;
        continue;
      }
      if (ch == '{' || ch == '[') {
        _depth++;
      } else if (ch == '}' || ch == ']') {
        _depth--;
      }
    }
  }

  /// 兜底：400ms 没有新日志，认为这一条已经打完。
  void flushIfIdle() {
    if (_current != null &&
        DateTime.now().millisecondsSinceEpoch - _lastFeedAt > 400) {
      finish();
    }
  }

  void finish() {
    final cur = _current;
    _current = null;
    _section = null;
    _sectionStarted = false;
    if (cur == null || cur.url.isEmpty) {
      return;
    }
    final respRaw = cur.resp.join('\n').trim();
    final limited = _limitText(respRaw, maxBodySize);

    dynamic respJson;
    var repaired = false;
    try {
      respJson = jsonDecode(respRaw);
    } catch (_) {
      // logcat 单条长度有限，超长响应会被硬切，JSON 字符串里可能出现裸换行
      final fixed = repairJsonStringBreaks(respRaw);
      if (fixed != respRaw) {
        try {
          respJson = jsonDecode(fixed);
          repaired = true;
        } catch (_) {
          respJson = null;
        }
      }
    }

    dynamic code;
    var msg = '';
    if (respJson is Map) {
      if (respJson['code'] != null) {
        code = respJson['code'];
      }
      if (respJson['msg'] != null && respJson['msg'].toString().isNotEmpty) {
        msg = respJson['msg'].toString();
      }
    }

    final String status;
    if (code == null) {
      status = 'unknown';
    } else if (code == 1) {
      status = 'ok';
    } else {
      status = 'error';
    }

    onRecord(NetLogRecord(
      id: ++_sequence,
      at: cur.at,
      time: cur.time,
      method: cur.method.isEmpty ? '?' : cur.method,
      url: cur.url,
      path: safePathOf(cur.url),
      biz: cur.biz.join('\n').trim(),
      req: cur.req.join('\n').trim(),
      resp: limited.text,
      respTruncated: limited.truncated,
      repaired: repaired,
      code: code,
      message: msg,
      status: status,
      size: respRaw.length,
    ));
  }

  _LimitedText _limitText(String text, int max) {
    if (text.length <= max) {
      return _LimitedText(text, false);
    }
    return _LimitedText(
      '${text.substring(0, max)}\n…（已截断，原始 ${text.length} 字符）',
      true,
    );
  }
}
