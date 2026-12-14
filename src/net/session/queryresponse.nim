import api

proc construct(self: var QueryResponse) {.impl: "queryresponse_construct".} =
  self.unk0 = 0
  self.strings = @[]
  self.documents = initHashMap[string, QueryResponseQueryListDocument](10)

proc destruct(self: var QueryResponseQueryListDocument) {.impl: "queryresponse_destruct".} =
  self.unk30 = ""
  self.unk2c = ""
  self.unk28 = ""
  self.unk24 = ""
  self.list18 = @[]
  self.unk14 = ""
  self.list8 = @[]
  self.unk4 = ""
  self.unk0 = ""

proc destruct(self: var QueryResponse) {.impl: "queryresponse_destructV2".} =
  self.documents.clear()
  self.strings = @[]
