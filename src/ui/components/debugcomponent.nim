import api

proc construct(self: DebugComponent, owner: UIControl) {.impl: "debugcomponent_construct".} =
  construct(UIComponent(self), owner)
  self.description = ""

proc destruct(self: DebugComponent) {.impl: "debugcomponent_destruct".} = discard

proc clone(self: DebugComponent, owner: UIControl): UIComponent {.impl: "debugcomponent_clone".} =
  let copy = newDebugComponent(owner)
  copy.description = self.description
  copy

proc getDescription(self: DebugComponent): string {.impl: "debugcomponent_getDescription".} = self.description

proc setDescription(self: DebugComponent, description: string) {.impl: "debugcomponent_setDescription".} = self.description = description
