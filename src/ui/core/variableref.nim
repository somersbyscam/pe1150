import api
import ui/core/uicoretypes

proc construct(self: var VariableRef) {.impl: "variableref_construct".} =
  self = VariableRef()
  self.variableType = LayoutVariableType(100)

proc construct(self: var VariableRef, control: UIControl, variableType: LayoutVariableType) {.impl: "variableref_constructV2".} =
  self.control = cast[pointer](control)
  self.weakControl = weak(control.weakRef())
  self.layoutComponent = nil
  self.variableType = variableType

  let layout = control.getComponent(LayoutComponent)
  self.layoutComponent = cast[pointer](layout)

proc construct2(self: var VariableRef, control: WeakRef[UIControl], variableType: LayoutVariableType) {.impl: "variableref_construct2".} =
  self.control = nil
  self.weakControl = control
  self.layoutComponent = nil
  self.variableType = variableType
  let locked = self.weakControl.lock()
  if locked != nil:
    self.control = cast[pointer](locked)
    let layout = locked.getComponent(LayoutComponent)
    self.layoutComponent = cast[pointer](layout)

proc isValid(self: VariableRef): bool {.impl: "variableref_isValid".} = int32(self.variableType) != 100 and self.weakControl.lock() != nil

proc `==`(self: VariableRef, other: VariableRef): bool {.impl: "variableref_operator".} =
  int32(self.variableType) == int32(other.variableType) and self.control == other.control and
    cast[pointer](self.weakControl.lock()) == cast[pointer](other.weakControl.lock())

proc getVariable(self: VariableRef): ptr LayoutVariable {.impl: "variableref_getVariable".} =
  if int32(self.variableType) == 100 or self.weakControl.lock() == nil:
    return nil
  cast[LayoutComponent](self.layoutComponent).getVariable(self.variableType)

proc getVariable(self: var VariableRef): ptr LayoutVariable {.impl: "variableref_getVariableV2".} =
  if int32(self.variableType) == 100 or self.weakControl.lock() == nil:
    return nil
  cast[LayoutComponent](self.layoutComponent).getVariable(self.variableType)

proc getControl(self: VariableRef): UIControl {.impl: "variableref_getControl".} = self.weakControl.lock()

proc getType(self: VariableRef): LayoutVariableType {.impl: "variableref_getType".} = self.variableType
