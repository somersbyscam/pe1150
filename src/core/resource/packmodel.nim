import api

proc construct(self: var PackModel) {.impl: "packmodel_construct".} =
  self.manifest = nil
  self.unk4 = ""
  self.report = newPackReport()
  self.unk64 = false

proc construct(self: var PackModel, manifest: PackManifest) {.impl: "packmodel_constructV2".} =
  self.manifest = manifest
  self.unk4 = ""
  self.report = newPackReport()
  self.unk64 = false
