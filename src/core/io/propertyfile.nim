import std/[algorithm, strutils]
import api

func fileLines(text: string): seq[string] =
  var start = 0
  while start < text.len:
    var e = text.find('\n', start)
    if e < 0:
      e = text.len
    result.add text[start ..< e]
    start = e + 1

proc readFileText(path: string): string =
  let size = McFile.getFileSize(path)
  if size > 0:
    var data: seq[uint8]
    if McFile.getFileData(path, 0'u64, uint64(size), data) > 0:
      result = newString(data.len)
      copyMem(addr result[0], addr data[0], data.len)

proc writeFileText(path: string, text: string) =
  var data = newSeq[uint8](text.len)
  if text.len > 0:
    copyMem(addr data[0], unsafeAddr text[0], text.len)
  discard McFile.writeFileData(path, 0'u64, uint64(text.len), data, "wb")

proc readPropertiesFromFile(T: typedesc[PropertyFile], path: string): seq[PropertyFileProperty] {.impl: "propertyfile_readPropertiesFromFile".} =
  for line in fileLines(readFileText(path)):
    let colon = line.find(':')
    if colon >= 0:
      result.add PropertyFileProperty(key: line[0 ..< colon], value: line[colon + 1 .. ^1])

proc savePropertiesToFile(T: typedesc[PropertyFile], path: string, properties: seq[PropertyFileProperty]) {.impl: "propertyfile_savePropertiesToFile".} =
  var text = ""
  for p in properties:
    text.add p.key
    text.add ':'
    text.add p.value
    text.add '\n'
  writeFileText(path, text)

proc readPropertyMapFromFile(T: typedesc[PropertyFile], path: string): SortedMap[string, string] {.impl: "propertyfile_readPropertyMapFromFile".} =
  for p in PropertyFile.readPropertiesFromFile(path):
    result[p.key] = p.value

proc savePropertyMapToFile(T: typedesc[PropertyFile], path: string, properties: SortedMap[string, string]) {.impl: "propertyfile_savePropertyMapToFile".} =
  var text = ""
  for k, v in properties:
    text.add k
    text.add ':'
    text.add v
    text.add '\n'
  writeFileText(path, text)
