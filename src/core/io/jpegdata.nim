import api

proc jheadClear(state: var JheadState) =
  state.sections.setLen(0)
  state.fileName = ""
  state.comments = ""
  state.unk478 = 0
  state.unk49c = 0
  state.unk4a0 = 0
  state.haveAll = 0

proc cString(data: seq[uint8], first: int): string =
  var i = first
  while i < data.len and data[i] != 0:
    result.add char(data[i])
    inc i

proc ReadJpgComments(T: typedesc[JpegData], path: cstring, dest: var string): bool {.impl: "jpegdata_ReadJpgComments".} =
  if not jheadReadJpegFile(JpegData.jhead, $path, 1):
    return false
  dest = JpegData.jhead.comments
  jheadClear(JpegData.jhead)
  true

proc WriteJpgComments(T: typedesc[JpegData], path: cstring, comment: string): bool {.impl: "jpegdata_WriteJpgComments".} =
  if comment.len == 0:
    return false
  JpegData.jhead.sections.setLen(0)
  JpegData.jhead.haveAll = 0
  let target = $path
  if target.len >= 0x3ff:
    return false
  jheadClear(JpegData.jhead)
  JpegData.jhead.unk478 = -1
  JpegData.jhead.unk4a0 = -1
  JpegData.jhead.unk49c = -1
  JpegData.jhead.fileName = if target.len > 0x400: target[0 ..< 0x400] else: target
  if not jheadReadJpegFile(JpegData.jhead, target, 3):
    return false
  var index = -1
  for i in 0 ..< JpegData.jhead.sections.len:
    if JpegData.jhead.sections[i].kind == 0xfe:
      index = i
      break
  if index < 0:

    template appMarker(i: int): bool =
      i < JpegData.jhead.sections.len and (JpegData.jhead.sections[i].kind and not 1'i32) == 0xe0
    var position = 0
    if appMarker(0):
      position = 1
      if appMarker(1):
        position = (if appMarker(2): 1 else: 0) or 2
    position = min(position, JpegData.jhead.sections.len)
    JpegData.jhead.sections.insert(JheadSection(data: @[0'u8, 2'u8, 0'u8], kind: 0xfe, size: 2), position)
    index = position
  if JpegData.jhead.sections[index].size - 2 > 16000:
    discard stdioFprintf(libcStderr(), "Truncating comment at 16000 chars\n")

  var text = ""
  for c in comment:
    if c == '\0':
      break
    text.add c
  if text == cString(JpegData.jhead.sections[index].data, 2):
    discard libcPuts("Comment not modified")
  else:
    let size = comment.len + 2
    JpegData.jhead.sections[index].size = int32(size)
    var data = newSeq[uint8](size)
    data[0] = uint8(size shr 8)
    data[1] = uint8(size and 0xff)
    for i in 0 ..< comment.len:
      data[i + 2] = uint8(comment[i])
    JpegData.jhead.sections[index].data = data
    let temp = target & ".t"
    discard libcUnlink(temp)
    discard McFile.rename(target, temp)
    discard jheadWriteJpegFile(JpegData.jhead, target)
    var stat: McFileStat
    if stdioStat(temp, stat) == 0:
      discard libcChmod(target, stat.mode and 0xffff'u32)
      discard libcUtime(target, stat.mtimeSec, stat.mtimeSec)
    discard libcUnlink(temp)
  jheadClear(JpegData.jhead)
  true
