import std/strutils
import api

proc fopen(self: ReadOnlyFileInterface, path: string, mode: string): pointer {.impl: "readonlyfileinterface_fopen".} =
  if mode.find('w') < 0:
    FileInterface_fopen(self, path, mode)
  else:
    nil

proc fwrite(self: ReadOnlyFileInterface, src: pointer, size: uint32, count: uint32, handle: pointer): uint32 {.impl: "readonlyfileinterface_fwrite".} =
  0

proc destruct(self: ReadOnlyFileInterface) {.impl: "readonlyfileinterface_destruct".} =
  discard
