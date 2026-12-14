import api

proc setColor(self: var ShaderColor, color: Color) {.impl: "shadercolor_setColor".} =
  self.color = color
  self.dirty = true

proc getColor(self: ShaderColor): Color {.impl: "shadercolor_getColor".} =
  self.color

proc isDirty(self: ShaderColor): bool {.impl: "shadercolor_isDirty".} =
  self.dirty

proc makeClean(self: var ShaderColor) {.impl: "shadercolor_makeClean".} =
  self.dirty = false
