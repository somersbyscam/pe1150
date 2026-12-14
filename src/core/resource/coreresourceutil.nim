import api

{.push raises: [].}

proc emptyTextureContainer*(): MceTextureContainer =
  result.rawImage = ""
  result.description.width = 0
  result.description.height = 0
  result.description.format = MceTextureFormat(0)
  result.description.arraySize = 1
  result.description.isCubemap = false
  result.description.mipCount = 1
  result.description.sampleDescription = MceSampleDescription(count: 1, quality: 0)
  result.description.bindFlags = MceBindFlagsBit(8)
  result.description.unk24 = false

proc openTextInput*(path: string, mode: int32 = 8): pointer =
  fstreamOpen(path, mode)

proc openTextOutput*(path: string): pointer =
  let stream = fstreamOpen(path, 0x30)
  if stream != nil and fstreamRdstate(stream) != 0:
    fstreamDestroy(stream)
    return nil
  stream

proc writeTextOutput*(stream: pointer, text: string) =
  fstreamWrite(stream, text)
  fstreamDestroy(stream)

proc writeWholeFile*(path: string, mode: string, data: string): int =
  let file = stdioFopen(path, mode)
  if file == nil:
    return -1
  let written = stdioFwrite(if data.len > 0: unsafeAddr data[0] else: nil, 1, uint32(data.len), file)
  discard stdioFclose(file)
  int(written)

proc readTextStream*(stream: pointer): string =
  fstreamGetline(stream, 0xff'u8, result)

proc cloneSourceReport*(src: PackSourceReport): ref PackSourceReport =
  new(result)
  result[] = src
  var id = result.reports.firstNode()
  while id != 0:
    let fresh = newPackReport()
    fresh[] = result.reports.nodeVal(id)[]
    result.reports.nodeVal(id) = fresh
    id = result.reports.nextNode(id)

{.pop.}
