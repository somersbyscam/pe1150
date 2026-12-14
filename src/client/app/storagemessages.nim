import api

proc storageStateMessage(T: typedesc[GlobalScope], state: int32): string {.impl: "storagemessages_storageStateMessage".} =
  case state
  of 1: "worldError.corrupted"
  of 2: "worldError.notFound"
  of 3: "worldError.IO"
  of 4: "worldError.notSupported"
  of 5: "worldError.invalidArguments"
  else: "worldError.unknown"
