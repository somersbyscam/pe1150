import api

proc join(T: typedesc[GlobalScope], prefix: string, tag: int8): string {.impl: "storagekeys_join".} =
  result = prefix
  result.add char(cast[uint8](tag))

proc join(T: typedesc[GlobalScope], prefix: string, tag: int8, index: uint32): string {.impl: "storagekeys_joinV2".} =
  result = GlobalScope.join(prefix, tag)
  result.add char(index and 0xff)
