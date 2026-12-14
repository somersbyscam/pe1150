import api

proc isDataEqual(self: DataItem, other: DataItem): bool {.impl: "dataitem_isDataEqual".} =
  self.kind == other.kind

proc destruct(self: DataItem) {.impl: "dataitem_destruct".} =
  discard
