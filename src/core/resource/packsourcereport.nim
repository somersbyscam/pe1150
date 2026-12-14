import api

proc slot(self: var PackSourceReport, identity: PackIdVersion): PackReport =
  var id = self.reports.findNode(identity)
  if id == 0:
    self.reports[identity] = newPackReport()
    id = self.reports.findNode(identity)
  self.reports.nodeVal(id)

proc merge(self: var PackSourceReport, other: PackSourceReport) {.impl: "packsourcereport_merge".} =
  for identity, report in other.reports.pairs:
    self.slot(identity)[] = report[]

proc addReport(self: var PackSourceReport, identity: PackIdVersion, report: PackReport) {.impl: "packsourcereport_addReport".} =
  self.slot(identity)[] = report[]

proc getReports(self: var PackSourceReport): var HashMap[PackIdVersion, PackReport] {.impl: "packsourcereport_getReports".} =
  self.reports

proc getReport(self: PackSourceReport, identity: PackIdVersion): PackReport {.impl: "packsourcereport_getReport".} =
  self.reports.getOrDefault(identity)

proc hasErrors(self: PackSourceReport): bool {.impl: "packsourcereport_hasErrors".} =
  for _, report in self.reports.pairs:
    if report.hasErrors():
      return true
  false
