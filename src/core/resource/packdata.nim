const
  packDir = "../../../resources/"
  fileList = staticRead(packDir & "files.txt")

proc splitLines(text: string): seq[string] {.compileTime.} =
  var line = ""
  for c in text:
    if c == '\n':
      if line.len != 0:
        result.add line
      line = ""
    elif c != '\r':
      line.add c
  if line.len != 0:
    result.add line

proc readAll(names: seq[string]): seq[(string, string)] {.compileTime.} =
  for name in names:
    result.add (name, staticRead(packDir & name))

const builtinPackFiles* = readAll(splitLines(fileList))
