import api
import game/components/componentstypes
import core/util/coreutiltext
from std/strutils import find

proc parseStrings*(T: typedesc[JsonUtil], json: JsonValue, dest: var seq[string]): bool =
  if json.isNull():
    return false
  if json.isString():
    dest.add json.asString("")
    return true
  if not json.isArray():
    return true
  for item in json:
    if not item.isString():
      JsonUtilParseHandler.get()[].postMessage("Found non-string while parsing string array.", jmsWarning)
      return false
    dest.add item.asString("")
  true

proc parseStrings*(T: typedesc[JsonUtil], json: JsonValue, dest: var SortedSet[string]): bool =
  if json.isNull():
    return false
  if json.isString():
    dest.incl json.asString("")
    return true
  if not json.isArray():
    return true
  for item in json:
    if not item.isString():
      JsonUtilParseHandler.get()[].postMessage("Found non-string while parsing string array.", jmsWarning)
      return false
    dest.incl item.asString("")
  true

proc parseRangeText*(text: string, lo: var float32, hi: var float32): bool =
  let open = text.find('[')
  if open < 0:
    var pos = 0
    var eof = false
    var fail = false
    streamGetFloat(text, pos, eof, fail, lo)
    hi = lo
    return true
  let close = text.find(']', open)
  if close < 0:
    return false

  let first = open + 1
  let inner = text[first ..< min(text.len, first + close - 1)]
  let parts = Util.split(inner, ',')
  var buf = parts[0]
  if parts.len > 1:
    buf.add ' '
    buf.add parts[1]
  var pos = 0
  var eof = false
  var fail = false
  streamGetFloat(buf, pos, eof, fail, lo)
  hi = lo
  streamGetFloat(buf, pos, eof, fail, hi)
  if hi < lo:
    swap(lo, hi)
  true

proc parseRangeText*(text: string, lo: var int32, hi: var int32): bool =
  let open = text.find('[')
  if open < 0:
    var pos = 0
    var eof = false
    var fail = false
    streamGetInt(text, pos, eof, fail, lo)
    hi = lo
    return true
  let close = text.find(']', open)
  if close < 0:
    return false
  let first = open + 1
  let inner = text[first ..< min(text.len, first + close - 1)]
  let parts = Util.split(inner, ',')
  var buf = parts[0]
  if parts.len > 1:
    buf.add ' '
    buf.add parts[1]
  var pos = 0
  var eof = false
  var fail = false
  streamGetInt(buf, pos, eof, fail, lo)
  hi = lo
  streamGetInt(buf, pos, eof, fail, hi)
  if hi < lo:
    swap(lo, hi)
  true
