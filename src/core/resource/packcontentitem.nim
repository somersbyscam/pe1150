import api

proc construct(self: PackContentItem, other: PackContentItem) {.impl: "packcontentitem_construct".} =
  self[] = other[]
  self.report = if other.report != nil: newPackReport(other.report) else: nil
  self.originalReport = if other.originalReport != nil: newPackReport(other.originalReport) else: nil
