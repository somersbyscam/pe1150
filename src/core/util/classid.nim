import api

var nextId: uint64

proc getNextID(T: typedesc[ClassID]): uint64 {.impl: "classid_getNextID".} =
  inc nextId
  nextId
