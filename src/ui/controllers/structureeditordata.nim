import api

proc construct(self: var StructureEditorData) {.impl: "structureeditordata_construct".} =
  self.structureName = ""
  self.unk4 = ""
  self.offset = StructureBlockEntity.DEFAULT_STRUCTURE_OFFSET
  self.size = StructureBlockEntity.DEFAULT_STRUCTURE_SIZE
  self.unk20 = true
  self.unk21 = false
  self.unk22 = false
  self.unk23 = false
  construct(self.settings)

proc construct(self: var StructureEditorData, other: StructureEditorData) {.impl: "structureeditordata_constructV2".} =
  self = other

proc assign(self: var StructureEditorData, other: StructureEditorData): var StructureEditorData {.impl: "structureeditordata_assign".} =
  self = other
  self
