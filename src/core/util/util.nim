import std/strutils
import std/parseutils
import api
import core/util/coreutiltext

const b64Chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

const cp437Table: array[128, string] = [
  "\xc3\x87", "\xc3\xbc", "\xc3\xa9", "\xc3\xa2", "\xc3\xa4", "\xc3\xa0", "\xc3\xa5", "\xc3\xa7",
  "\xc3\xaa", "\xc3\xab", "\xc3\xa8", "\xc3\xaf", "\xc3\xae", "\xc3\xac", "\xc3\x84", "\xc3\x85",
  "\xc3\x89", "\xc3\xa6", "\xc3\x86", "\xc3\xb4", "\xc3\xb6", "\xc3\xb2", "\xc3\xbb", "\xc3\xb9",
  "\xc3\xbf", "\xc3\x96", "\xc3\x9c", "\xc2\xa2", "\xc2\xa3", "\xc2\xa5", "\xe2\x82\xa7", "\xc6\x92",
  "\xc3\xa1", "\xc3\xad", "\xc3\xb3", "\xc3\xba", "\xc3\xb1", "\xc3\x91", "\xc2\xaa", "\xc2\xba",
  "\xc2\xbf", "\xe2\x8c\x90", "\xc2\xac", "\xc2\xbd", "\xc2\xbc", "\xc2\xa1", "\xc2\xab", "\xc2\xbb",
  "\xe2\x96\x91", "\xe2\x96\x92", "\xe2\x96\x93", "\xe2\x94\x82", "\xe2\x94\xa4", "\xe2\x95\xa1", "\xe2\x95\xa2", "\xe2\x95\x96",
  "\xe2\x95\x95", "\xe2\x95\xa3", "\xe2\x95\x91", "\xe2\x95\x97", "\xe2\x95\x9d", "\xe2\x95\x9c", "\xe2\x95\x9b", "\xe2\x94\x90",
  "\xe2\x94\x94", "\xe2\x94\xb4", "\xe2\x94\xac", "\xe2\x94\x9c", "\xe2\x94\x80", "\xe2\x94\xbc", "\xe2\x95\x9e", "\xe2\x95\x9f",
  "\xe2\x95\x9a", "\xe2\x95\x94", "\xe2\x95\xa9", "\xe2\x95\xa6", "\xe2\x95\xa0", "\xe2\x95\x90", "\xe2\x95\xac", "\xe2\x95\xa7",
  "\xe2\x95\xa8", "\xe2\x95\xa4", "\xe2\x95\xa5", "\xe2\x95\x99", "\xe2\x95\x98", "\xe2\x95\x92", "\xe2\x95\x93", "\xe2\x95\xab",
  "\xe2\x95\xaa", "\xe2\x94\x98", "\xe2\x94\x8c", "\xe2\x96\x88", "\xe2\x96\x84", "\xe2\x96\x8c", "\xe2\x96\x90", "\xe2\x96\x80",
  "\xce\xb1", "\xc3\x9f", "\xce\x93", "\xcf\x80", "\xce\xa3", "\xcf\x83", "\xc2\xb5", "\xcf\x84",
  "\xce\xa6", "\xce\x98", "\xce\xa9", "\xce\xb4", "\xe2\x88\x9e", "\xcf\x86", "\xce\xb5", "\xe2\x88\xa9",
  "\xe2\x89\xa1", "\xc2\xb1", "\xe2\x89\xa5", "\xe2\x89\xa4", "\xe2\x8c\xa0", "\xe2\x8c\xa1", "\xc3\xb7", "\xe2\x89\x88",
  "\xc2\xb0", "\xe2\x88\x99", "\xc2\xb7", "\xe2\x88\x9a", "\xe2\x81\xbf", "\xc2\xb2", "\xe2\x96\xa0", "\xc2\xa0"]

const cp1252Table: array[128, string] = [
  "\xe2\x82\xac", "\xc2\x81", "\xe2\x80\x9a", "\xc6\x92", "\xe2\x80\x9e", "\xe2\x80\xa6", "\xe2\x80\xa0", "\xe2\x80\xa1",
  "\xcb\x86", "\xe2\x80\xb0", "\xc5\xa0", "\xe2\x80\xb9", "\xc5\x92", "\xc2\x8d", "\xc5\xbd", "\xc2\x8f",
  "\xc2\x90", "\xe2\x80\x98", "\xe2\x80\x99", "\xe2\x80\x9c", "\xe2\x80\x9d", "\xe2\x80\xa2", "\xe2\x80\x93", "\xe2\x80\x94",
  "\xcb\x9c", "\xe2\x84\xa2", "\xc5\xa1", "\xe2\x80\xba", "\xc5\x93", "\xc2\x9d", "\xc5\xbe", "\xc5\xb8",
  "\xc2\xa0", "\xc2\xa1", "\xc2\xa2", "\xc2\xa3", "\xc2\xa4", "\xc2\xa5", "\xc2\xa6", "\xc2\xa7",
  "\xc2\xa8", "\xc2\xa9", "\xc2\xaa", "\xc2\xab", "\xc2\xac", "\xc2\xad", "\xc2\xae", "\xc2\xaf",
  "\xc2\xb0", "\xc2\xb1", "\xc2\xb2", "\xc2\xb3", "\xc2\xb4", "\xc2\xb5", "\xc2\xb6", "\xc2\xb7",
  "\xc2\xb8", "\xc2\xb9", "\xc2\xba", "\xc2\xbb", "\xc2\xbc", "\xc2\xbd", "\xc2\xbe", "\xc2\xbf",
  "\xc3\x80", "\xc3\x81", "\xc3\x82", "\xc3\x83", "\xc3\x84", "\xc3\x85", "\xc3\x86", "\xc3\x87",
  "\xc3\x88", "\xc3\x89", "\xc3\x8a", "\xc3\x8b", "\xc3\x8c", "\xc3\x8d", "\xc3\x8e", "\xc3\x8f",
  "\xc3\x90", "\xc3\x91", "\xc3\x92", "\xc3\x93", "\xc3\x94", "\xc3\x95", "\xc3\x96", "\xc3\x97",
  "\xc3\x98", "\xc3\x99", "\xc3\x9a", "\xc3\x9b", "\xc3\x9c", "\xc3\x9d", "\xc3\x9e", "\xc3\x9f",
  "\xc3\xa0", "\xc3\xa1", "\xc3\xa2", "\xc3\xa3", "\xc3\xa4", "\xc3\xa5", "\xc3\xa6", "\xc3\xa7",
  "\xc3\xa8", "\xc3\xa9", "\xc3\xaa", "\xc3\xab", "\xc3\xac", "\xc3\xad", "\xc3\xae", "\xc3\xaf",
  "\xc3\xb0", "\xc3\xb1", "\xc3\xb2", "\xc3\xb3", "\xc3\xb4", "\xc3\xb5", "\xc3\xb6", "\xc3\xb7",
  "\xc3\xb8", "\xc3\xb9", "\xc3\xba", "\xc3\xbb", "\xc3\xbc", "\xc3\xbd", "\xc3\xbe", "\xc3\xbf"]

func mapBytes(s: string, table: array[128, string]): string =
  for c in s:
    if byte(c) >= 128:
      result.add table[int(byte(c)) - 128]
    else:
      result.add c

func getLines(s: string, delim: char): seq[string] =
  if s.len == 0:
    return
  result = s.split(delim)
  if result[^1].len == 0:
    result.setLen(result.len - 1)

func parseStrictInt(s: string, v: var int32): bool =
  if s.len == 0 or not (s[0] == '-' or s[0] in {'0' .. '9'}):
    return false
  var i = 0
  let neg = s[0] == '-'
  if neg:
    inc i
  var acc = 0'i64
  var digits = 0
  while i < s.len and s[i] in {'0' .. '9'}:
    acc = acc * 10 + int64(ord(s[i]) - ord('0'))
    if acc > 2147483648'i64:
      return false
    inc digits
    inc i
  if digits == 0:
    return false
  if neg:
    acc = -acc
  if acc > 2147483647'i64 or acc < -2147483648'i64:
    return false
  while i < s.len:
    if s[i] notin {' ', '\t', '\n', '\v', '\f', '\r'}:
      return false
    inc i
  v = int32(acc)
  true

func lastSeparator(s: string): int =
  result = -1
  for i in countdown(s.high, 0):
    if s[i] == '/' or s[i] == '\\':
      return i

proc getPoint(T: typedesc[Util], a: float32, b: float32, t: float32): float32 {.impl: "util_getPoint".} =
  (b - a) * t + a

proc getBezier(T: typedesc[Util], a: float32, b: float32, c: float32, t: float32): float32 {.impl: "util_getBezier".} =
  let p = (b - a) * t + a
  (((c - b) * t + b) - p) * t + p

proc base64_encode(T: typedesc[Util], data: string, pad: bool): string {.impl: "util_base64encode".} =
  Util.base64_encode(cast[ptr uint8](cstring(data)), uint32(data.len), pad)

proc base64_encode(T: typedesc[Util], data: ptr uint8, size: uint32, pad: bool): string {.impl: "util_base64encodeV2".} =
  let src = cast[ptr UncheckedArray[uint8]](data)
  var buf: array[3, uint8]
  var n = 0
  for k in 0 ..< int(size):
    buf[n] = src[k]
    inc n
    if n == 3:
      result.add b64Chars[int(buf[0] shr 2)]
      result.add b64Chars[int(((buf[0] and 3) shl 4) or (buf[1] shr 4))]
      result.add b64Chars[int(((buf[1] and 0xf) shl 2) or (buf[2] shr 6))]
      result.add b64Chars[int(buf[2] and 0x3f)]
      n = 0
  if n != 0:
    for j in n ..< 3:
      buf[j] = 0
    let tail = [((buf[0] and 3) shl 4) or (buf[1] shr 4), ((buf[1] and 0xf) shl 2) or (buf[2] shr 6), buf[2] and 0x3f]
    result.add b64Chars[int(buf[0] shr 2)]
    for j in 0 ..< n:
      result.add b64Chars[int(tail[j])]
    if n < 3 and pad:
      for j in n ..< 3:
        result.add '='

proc base64_decode(T: typedesc[Util], data: string): string {.impl: "util_base64decode".} =
  var quad: array[4, uint8]
  var n = 0
  proc idx(c: uint8): uint8 =
    let p = b64Chars.find(char(c))
    if p < 0: 0xff'u8 else: uint8(p)
  proc decodeQuad(q: array[4, uint8]): array[3, uint8] =
    let a = idx(q[0])
    let b = idx(q[1])
    let c = idx(q[2])
    let d = idx(q[3])
    [((b shr 4) and 3) or (a shl 2), ((c shr 2) and 0xf) or (b shl 4), c * 64'u8 + d]
  if data.len != 0:
    var c = uint8(data[0])
    if c != uint8('='):
      var k = 1
      while true:
        if (c or 4'u8) != 0x2f'u8 and not isAlphaNumeric(char(c)):
          break
        quad[n] = c
        inc n
        if n == 4:
          let o = decodeQuad(quad)
          result.add char(o[0])
          result.add char(o[1])
          result.add char(o[2])
          n = 0
        if k == data.len:
          break
        c = uint8(data[k])
        inc k
        if c == uint8('='):
          break
    if n != 0:
      for j in n ..< 4:
        quad[j] = 0
      let o = decodeQuad(quad)
      for j in 0 ..< n - 1:
        result.add char(o[j])

proc stackCompressor(): LeveldbZlibCompressor =
  LeveldbZlibCompressor(inputBytes: 0, compressedBytes: 0, uniqueCompressionID: 2, compressionLevel: 7)

proc compress(T: typedesc[Util], data: string): string {.impl: "util_compress".} =
  LeveldbZlibCompressor_compressImpl(stackCompressor(), cstring(data), uint32(data.len), result)

proc decompress(T: typedesc[Util], data: string): string {.impl: "util_decompress".} =
  discard LeveldbZlibCompressor_decompress(stackCompressor(), cstring(data), uint32(data.len), result)

proc decompress(T: typedesc[Util], data: string, ok: var bool): string {.impl: "util_decompressV2".} =
  ok = LeveldbZlibCompressor_decompress(stackCompressor(), cstring(data), uint32(data.len), result)

proc toHex(T: typedesc[Util], v: char): char {.impl: "util_toHex".} =
  "0123456789abcdef"[ord(v) and 0xf]

proc removeIllegalChars(T: typedesc[Util], s: string): string {.impl: "util_removeIllegalChars".} =
  result = s
  for c in "/\n\r\t\x0c`?*\\<>|\":":
    result.removeAllOf($c)

proc stringReplace(T: typedesc[Util], s: var string, what: string, with: string, maxCount: int32) {.impl: "util_stringReplace".} =
  if maxCount == 0:
    return
  var left = maxCount
  var pos = 0
  while true:
    pos = s.find(what, pos)
    if pos < 0:
      return
    dec left
    s = s[0 ..< pos] & with & s[pos + what.len .. ^1]
    if left == 0:
      return
    pos += with.len

proc startsWith(T: typedesc[Util], s: string, prefix: string): bool {.impl: "util_startsWith".} =
  if prefix.len > s.len:
    return false
  for i in 0 ..< prefix.len:
    if prefix[i] != s[i]:
      return false
  true

proc getExtension(T: typedesc[Util], path: string): string {.impl: "util_getExtension".} =
  let dot = path.rfind('.')
  result = if dot < 0: "" else: path[dot + 1 .. ^1]

  if result.find('/') >= 0:
    result = ""

proc getFileName(T: typedesc[Util], path: string): string {.impl: "util_getFileName".} =
  let start = lastSeparator(path) + 1
  let dot = path.rfind('.')
  if dot < 0 or dot <= start:
    path[start .. ^1]
  else:
    path[start ..< dot]

proc getFileNameWithExt(T: typedesc[Util], path: string): string {.impl: "util_getFileNameWithExt".} =
  path[lastSeparator(path) + 1 .. ^1]

proc getDirectory(T: typedesc[Util], path: string): string {.impl: "util_getDirectory".} =
  let sep = lastSeparator(path)
  if sep < 0: path else: path[0 ..< sep]

proc stringIsInVector(T: typedesc[Util], list: seq[string], s: string): bool {.impl: "util_stringIsInVector".} =
  for e in list:
    if e.len == s.len:
      var same = true
      for i in 0 ..< e.len:
        if toUpperAscii(e[i]) != toUpperAscii(s[i]):
          same = false
          break
      if same:
        return true
  false

proc endsWith(T: typedesc[Util], s: string, suffix: string): bool {.impl: "util_endsWith".} =
  suffix.len <= s.len and s.find(suffix) >= 0

proc stringTrim(T: typedesc[Util], s: string): string {.impl: "util_stringTrim".} =
  Util.stringTrim(s, " \t\n\r", true, true)

proc stringTrim(T: typedesc[Util], s: string, chars: string, left: bool, right: bool): string {.impl: "util_stringTrimV2".} =
  if not (left or right) or s.len == 0 or chars.len == 0:
    return ""
  var first = 0
  if left:
    while first < s.len and s[first] in chars:
      inc first

  var last = s.len - 1
  if first < s.len and right:
    var i = s.len - 1
    while true:
      if s[i] notin chars:
        last = i
        break
      last = i - 1
      if not (first < i):
        break
      i = last
  if last + 1 > first: s[first .. last] else: ""

proc trimVectorStrings(T: typedesc[Util], list: var seq[string]) {.impl: "util_trimVectorStrings".} =
  for i in 0 ..< list.len:
    list[i] = Util.stringTrim(list[i])

proc split(T: typedesc[Util], s: string, delim: char): seq[string] {.impl: "util_split".} =
  if s.len != 0:
    var pos = 0
    while true:
      var e = s.find(delim, pos)
      if e < 0:
        e = s.len
      result.add s[pos ..< e]
      pos = e + 1
      if pos >= s.len:
        break

proc split(T: typedesc[Util], s: string, delims: seq[string], keepEmpty: bool): seq[string] {.impl: "util_splitV2".} =
  for line in getLines(s, '\n'):
    var cur = ""
    for ch in line:
      cur.add ch
      var token = ""
      for d in delims:
        if d.len <= cur.len and token.len < d.len and cur[cur.len - d.len .. ^1] == d:
          token = d
      if token.len != 0:
        let rest = cur.len - token.len
        if rest != 0:
          result.add cur[0 ..< rest]
        if keepEmpty:
          result.add token
        cur = ""
    if cur.len != 0:
      result.add cur

proc splitLines(T: typedesc[Util], s: string): seq[string] {.impl: "util_splitLines".} =
  var start = 0
  while true:
    let e = s.find('\n', start)
    if e < 0:
      break
    result.add s[start ..< e]
    start = e + 1

proc hashCode(T: typedesc[Util], s: string): int32 {.impl: "util_hashCode".} =
  for c in s:
    result = int32(cast[int8](c)) +% result *% 0x1f

proc removeAll(T: typedesc[Util], s: var string, what: ptr cstring, count: int32) {.impl: "util_removeAll".} =
  let list = cast[ptr UncheckedArray[cstring]](what)
  for i in 0 ..< int(count):
    s.removeAllOf($list[i])

proc removeAllColorCodes(T: typedesc[Util], s: string): string {.impl: "util_removeAllColorCodes".} =
  var state = 0
  for c in s:
    case state
    of 0:
      if byte(c) == 0xc2:
        state = 1
      else:
        result.add c
    of 1:
      if byte(c) == 0xa7:
        state = 2
      else:
        result.add char(0xc2)
        result.add c
        state = 0
    else:
      state = 0

proc safeString(T: typedesc[Util], s: cstring): string {.impl: "util_safeString".} =
  if s == nil: "" else: $s

proc utf8len(T: typedesc[Util], s: string, countAll: bool): int32 {.impl: "util_utf8len".} =
  var pos = 0
  var cp: int32
  var n = utf8Iterate(s, pos, cp)
  if n > 0:
    if countAll:
      while n > 0:
        pos += int(n)
        inc result
        n = utf8Iterate(s, pos, cp)
    else:
      var rem = s.len - pos
      while n > 0:
        pos += int(n)
        rem -= int(n)
        if rem <= 0:
          inc result
        elif cp == 0xa7:
          inc pos
          dec rem
        else:
          inc result
        n = utf8Iterate(s, pos, cp)

proc utf8substring(T: typedesc[Util], s: string, start: int32, stop: int32): string {.impl: "util_utf8substring".} =
  var pos = 0
  var idx = 0'i32
  var cp: int32
  if stop < 0:
    while true:
      let n = utf8Iterate(s, pos, cp)
      if n <= 0:
        break
      if start <= idx:
        result.add s[pos ..< pos + int(n)]
      pos += int(n)
      inc idx
  else:
    while true:
      let n = utf8Iterate(s, pos, cp)
      if n < 1:
        return
      if start <= idx and idx < stop:
        result.add s[pos ..< pos + int(n)]
      pos += int(n)
      inc idx
      if not (idx < stop):
        break

proc appendUtf8Character(T: typedesc[Util], s: var string, codepoint: int32) {.impl: "util_appendUtf8Character".} =
  s.add utf8Encode(codepoint)

proc simpleFormat(T: typedesc[Util], fmt: string, args: seq[string]): string {.impl: "util_simpleFormat".} =
  var escaped = false
  var normal = true
  var pending = false
  var idx = 0
  for c in fmt:
    if normal:
      if escaped:
        result.add c
        escaped = false
      elif c == '%':
        pending = true
      elif c == '\x7f':
        result.add c
        escaped = true
      else:
        result.add c
    else:
      if c == '%':
        result.add '%'
      else:
        if idx < args.len:
          result.add args[idx]
          inc idx
        result.add c
      pending = false
    normal = not pending
  if pending and idx < args.len:
    result.add args[idx]

type
  FormatArgs = object
    list: seq[FormatArg]
    at: int

proc formatNext(src: var FormatArgs, want: FormatWant): FormatSlot =
  if src.at < src.list.len:
    let a = src.list[src.at]
    inc src.at
    result = FormatSlot(i: a.i, f: a.f, s: a.s)

proc format(T: typedesc[Util], fmt: string, args: openArray[FormatArg]): string {.impl: "util_format".} =
  var src = FormatArgs(list: @args)
  cutAtNul(formatBionic(cutAtNul(fmt), src))

proc urlEncode(T: typedesc[Util], s: string): string {.impl: "util_urlEncode".} =
  for c in s:
    let b = byte(c)
    if b == 0xff or not (isAlphaNumeric(c) or c == '-' or c == '.' or c == '~' or c == '_'):
      result.add '%'
      result.add toHex(int(b), 2)
    else:
      result.add c

proc toNiceString(T: typedesc[Util], v: int32): string {.impl: "util_toNiceString".} =
  if v < 10000:
    $v
  elif v < 10000000:
    $(v div 1000) & "k"
  else:
    $(v div 1000000) & "M"

proc toString(T: typedesc[Util], v: float32): string {.impl: "util_toString".} =
  $ftoi(v)

proc toLower(T: typedesc[Util], s: string): string {.impl: "util_toLower".} =
  result = s
  for i in 0 ..< result.len:
    result[i] = toLowerAscii(result[i])

proc toUpper(T: typedesc[Util], s: string): string {.impl: "util_toUpper".} =
  result = s
  for i in 0 ..< result.len:
    result[i] = toUpperAscii(result[i])

proc compareNoCase(T: typedesc[Util], a: string, b: string): bool {.impl: "util_compareNoCase".} =
  if a.len != b.len:
    return false
  for i in 0 ..< a.len:
    if toUpperAscii(a[i]) != toUpperAscii(b[i]):
      return false
  true

proc freeStringMemory(T: typedesc[Util], s: var string) {.impl: "util_freeStringMemory".} =
  s = ""

proc countWordOccurrences(T: typedesc[Util], s: string, word: string): int32 {.impl: "util_countWordOccurrences".} =
  var pos = 0
  while true:
    pos = s.find(word, pos)
    if pos < 0:
      break
    pos += word.len
    inc result

proc isValidPath(T: typedesc[Util], path: string): bool {.impl: "util_isValidPath".} =
  for c in path:
    if c == '\n' or c == '\r':
      return false
  true

proc formatTickDuration(T: typedesc[Util], ticks: int32): string {.impl: "util_formatTickDuration".} =
  let secs = (ticks div 20) mod 60
  if secs < 10:
    $(ticks div 0x4b0) & ":0" & $secs
  else:
    $(ticks div 0x4b0) & ":" & $secs

proc getFilesizeString(T: typedesc[Util], size: uint64): string {.impl: "util_getFilesizeString".} =
  let value = float32(size)
  var precision = 1
  var factor = cast[float32](0x35800000'u32)
  var key = "playscreen.fileSize.MB"
  if size <= 0xfffff'u64:
    precision = 2
  elif value >= cast[float32](0x4e800000'u32):
    key = "playscreen.fileSize.GB"
    factor = cast[float32](0x30800000'u32)

  result = formatFixed(float64(value * factor), precision, true) & I18n.get(key)
  if I18n.getCurrentLanguage().getCommaSeperator():
    for c in result.mitems:
      if c == '.':
        c = ','

proc splitString(T: typedesc[Util], s: string, delim: char, dest: var seq[string]) {.impl: "util_splitString".} =
  dest.add getLines(s, delim)

proc stringContains(T: typedesc[Util], s: string, c: char): bool {.impl: "util_stringContains".} =
  s.find(c) >= 0

proc toInt(T: typedesc[Util], s: string, dest: var int32): int32 {.impl: "util_toInt".} =
  var v = dest
  if parseStrictInt(s, v):
    dest = v
    return 0
  1

proc toInt(T: typedesc[Util], s: string, dest: var int32, lo: int32, hi: int32): int32 {.impl: "util_toIntV2".} =
  var v = dest
  let status = Util.toInt(s, v)
  if status != 0:
    return status
  if v < lo:
    return 2
  if v > hi:
    return 3
  dest = v
  0

proc boolToString(T: typedesc[Util], v: bool): string {.impl: "util_boolToString".} =
  if v: "true" else: "false"

proc toBool(T: typedesc[Util], s: string, dest: var bool): int32 {.impl: "util_toBool".} =
  let l = Util.toLower(s)
  if l == "true" or l == "1" or l == "yes":
    dest = true
    return 1
  if l == "false" or l == "0" or l == "no":
    dest = false
    return 1
  0

proc toString(T: typedesc[Util], s: seq[int32]): string {.impl: "util_toStringV2".} =
  let size = libcWcstombs(nil, s, 0)
  doAssert size != high(uint32)
  result = newString(int(size))
  discard libcWcstombs(if size > 0: addr result[0] else: nil, s, size)

proc toString(T: typedesc[Util], s: string): string {.impl: "util_toStringV3".} =
  s

proc toWideString(T: typedesc[Util], s: string): seq[int32] {.impl: "util_toWideString".} =
  let size = libcMbstowcs(nil, s, 0)
  doAssert size != high(uint32)
  result = newSeq[int32](int(size))
  discard libcMbstowcs(if size > 0: addr result[0] else: nil, s, size)

proc isValidIPv4(T: typedesc[Util], s: string): bool {.impl: "util_isValidIPv4".} =
  Util.isValidIP(s, true, false)

func ipV4Group(p: string): int32 =
  let t = cutAtNul(p)
  if t.len == 0: -1'i32 else: bionicAtoi(t)

func ipV6Group(p: string): int32 =
  let t = cutAtNul(p)
  var acc = 0'u32
  for c in t:
    case c
    of '0' .. '9': acc = acc * 16 + uint32(ord(c) - ord('0'))
    of 'a' .. 'f': acc = acc * 16 + uint32(ord(c) - ord('a') + 10)
    of 'A' .. 'F': acc = acc * 16 + uint32(ord(c) - ord('A') + 10)
    else: break
  cast[int32](acc)

proc isValidIP(T: typedesc[Util], s: string, allowV4: bool, allowV6: bool): bool {.impl: "util_isValidIP".} =
  let isV6 = s.find(':') >= 0
  var maxChars = 4
  var groups = 4
  var limit = 0xff'u32
  var sep = '.'
  if isV6:
    if not allowV6:
      return false
    maxChars = 5
    groups = 8
    limit = 0xffff'u32
    sep = ':'
  elif not allowV4:
    return false
  var values: array[8, uint32]
  for k in 0 ..< groups:
    values[k] = 0xffffffff'u32
  var buf = ""
  var count = 0
  var doubled = false
  var cursor = 0
  while true:
    var stop = s.len
    if cursor != s.len:
      var left = maxChars
      while true:
        dec left
        let c = s[cursor]
        if c == sep:
          stop = cursor
          break
        if left == 0:
          return false
        var keep = '0'
        if c != '0':
          let one = $c
          let r = if isV6: ipV6Group(one) else: ipV4Group(one)
          if r == 0:
            return false
          keep = c
        buf.add keep
        inc cursor
        stop = s.len
        if cursor == s.len:
          break
    if stop != 0 and s[stop - 1] == sep:
      if doubled:
        return false
      doubled = isV6
      if stop == s.len:
        return false
    let v = cast[uint32](if isV6: ipV6Group(buf) else: ipV4Group(buf))
    values[count] = v
    if v == 0xffffffff'u32:
      return false
    buf.setLen(0)
    inc count
    if stop == s.len:
      break
    if count == groups:
      return false
    cursor = stop + 1
  if doubled:
    for k in count ..< groups:
      values[k] = 0
  for k in 0 ..< groups:
    if limit < values[k]:
      return false
  true

proc isValidIPv6(T: typedesc[Util], s: string): bool {.impl: "util_isValidIPv6".} =
  Util.isValidIP(s, false, true)

proc normalizeLineEndings(T: typedesc[Util], s: var string) {.impl: "util_normalizeLineEndings".} =
  for pat in ["\r\n", "\r"]:
    var pos = 0
    while true:
      pos = s.find(pat, pos)
      if pos < 0:
        break
      s = s[0 ..< pos] & Util.NEW_LINE & s[pos + pat.len .. ^1]
      pos += Util.NEW_LINE.len

proc cp437ToUTF8(T: typedesc[Util], s: string): string {.impl: "util_cp437ToUTF8".} =
  mapBytes(s, cp437Table)

proc cp1252ToUTF8(T: typedesc[Util], s: string): string {.impl: "util_cp1252ToUTF8".} =
  mapBytes(s, cp1252Table)

proc isValidUTF8(T: typedesc[Util], s: string): bool {.impl: "util_isValidUTF8".} =
  var pos = 0
  var cp: int32
  var n: int32
  while true:
    n = utf8Iterate(s, pos, cp)
    if n < 1:
      break
    pos += int(n)
  n != utf8InvalidError

proc fillChest(T: typedesc[UtilLootTableUtils], level: Level, container: Container, random: var Random, tableName: string) {.impl: "util_fillChest".} =
  if level.isClientSide():
    return
  let table = level.getLootTables().lookupByName(tableName, level.getServerResourcePackManager())
  if table == nil:
    return
  var builder = initLootTableContextBuilder(level)
  var context = builder.create()
  table.fill(container, random, context)

proc toInt(T: typedesc[Util], s: string, dest: var int16): int32 {.impl: "util_toIntV3".} =
  if s.len == 0 or not (s[0] == '-' or s[0] in {'0' .. '9'}):
    return 1
  var i = 0
  let neg = s[0] == '-'
  if neg:
    inc i
  var acc = 0'i64
  var digits = 0
  while i < s.len and s[i] in {'0' .. '9'}:
    acc = acc * 10 + int64(ord(s[i]) - ord('0'))
    if acc > 32768'i64:
      return 1
    inc digits
    inc i
  if digits == 0:
    return 1
  if neg:
    acc = -acc
  if acc > 32767'i64 or acc < -32768'i64:
    return 1
  while i < s.len:
    if s[i] notin {' ', '\t', '\n', '\v', '\f', '\r'}:
      return 1
    inc i
  dest = int16(acc)
  0

proc toInt(T: typedesc[Util], s: string, dest: var int64): int32 {.impl: "util_toIntV4".} =
  if s.len == 0 or not (s[0] == '-' or s[0] in {'0' .. '9'}):
    return 1
  var i = 0
  let negative = s[0] == '-'
  if negative:
    inc i
  let limit = if negative: 9223372036854775808'u64 else: 9223372036854775807'u64
  var acc = 0'u64
  var digits = 0
  var overflow = false
  while i < s.len and s[i] in {'0' .. '9'}:
    let digit = uint64(ord(s[i]) - ord('0'))
    if not overflow:
      if acc > (limit - digit) div 10'u64:
        overflow = true
      else:
        acc = acc * 10'u64 + digit
    inc digits
    inc i
  if digits == 0 or overflow:
    return 1
  while i < s.len:
    if s[i] notin {' ', '\t', '\n', '\v', '\f', '\r'}:
      return 1
    inc i
  dest = if negative: cast[int64](0'u64 - acc) else: cast[int64](acc)
  0

proc toFloat(T: typedesc[Util], s: string, dest: var float32): int32 {.impl: "util_toFloat".} =
  if s.len == 0 or not (s[0] in {'-', '.'} or s[0] in {'0' .. '9'}):
    return 1
  var i = 0
  if s[0] == '-':
    inc i
  var digits = 0
  while i < s.len and s[i] in {'0' .. '9'}:
    inc i
    inc digits
  if i < s.len and s[i] == '.':
    inc i
    while i < s.len and s[i] in {'0' .. '9'}:
      inc i
      inc digits
  if digits == 0:
    return 1
  if i < s.len and s[i] in {'e', 'E'}:
    inc i
    if i < s.len and s[i] in {'+', '-'}:
      inc i
    var expDigits = 0
    while i < s.len and s[i] in {'0' .. '9'}:
      inc i
      inc expDigits
    if expDigits == 0:
      return 1
  let stop = i
  while i < s.len:
    if s[i] notin {' ', '\t', '\n', '\v', '\f', '\r'}:
      return 1
    inc i
  var value = 0.0
  if parseFloat(s[0 ..< stop], value) == 0:
    return 1
  let narrowed = float32(value)
  if narrowed == Inf or narrowed == -Inf:
    return 1
  dest = narrowed
  0
