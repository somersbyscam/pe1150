import api

proc construct(self: var MeasureResult, text: string, size: GlmVec2, lineWidths: seq[int32], a3: float32) {.impl: "measureresult_construct".} =
  self.text = text
  self.size = size
  self.lineWidths = lineWidths
  self.unk18 = a3
