import api
import ui/core/uicoretypes

const allLayoutVariableTypes = [0'i32, 1, 2, 3, 4, 5, 6, 7, 8, 9]

proc construct(self: LayoutVariables) {.impl: "layoutvariables_construct".} = self.variables = @[]

proc invalidate(self: LayoutVariables, variable: var VariableRef, force: bool) {.impl: "layoutvariables_invalidate".} =
  let target = variable.getVariable()
  if target != nil:
    let variables {.cursor.} = self
    let record = proc (dependant: VariableRef) {.closure, raises: [].} =
      variables.variables.add LayoutVariablesUnsatisfiedVar(variable: dependant)
    target[].invalidate(record, force)
    self.variables.add LayoutVariablesUnsatisfiedVar(variable: variable)

proc reinitialize(self: LayoutVariables, variable: var VariableRef) {.impl: "layoutvariables_reinitialize".} =
  let layoutVariable = variable.getVariable()
  if layoutVariable != nil:
    layoutVariable[].reinitialize()

proc solve(self: LayoutVariables): uint32 {.impl: "layoutvariables_solve".} =
  if self.variables.len == 0:
    return 0
  var flags = 0'u32
  var remaining = self.variables.len
  while true:
    var unsatisfied = 0
    var i = 0
    while i < self.variables.len:
      if not self.variables[i].done:
        let target = self.variables[i].variable.getVariable()
        if target != nil:
          if not target[].isSatisfied():
            if not target[].isSatisfiable():
              inc unsatisfied
              inc i
              continue
            flags = flags or target[].satisfy()
          self.variables[i].done = true
      inc i
    if remaining <= unsatisfied:
      if unsatisfied > 0:
        self.traceUnsolvableGraph(int32(unsatisfied))
      break
    remaining = unsatisfied
  self.traceVariablesForDebugControls()
  self.variables.setLen(0)
  result = flags

proc traceUnsolvableGraph(self: LayoutVariables, a0: int32) {.impl: "layoutvariables_traceUnsolvableGraph".} =
  for entry in self.variables:
    var reference = entry.variable
    let variable = reference.getVariable()
    if variable != nil and not variable[].isSatisfied():
      discard variable[].toString(LayoutVariableStringType(1))

proc traceVariablesForDebugControls(self: LayoutVariables) {.impl: "layoutvariables_traceVariablesForDebugControls".} =
  var i = 0
  while i < self.variables.len:
    let control = self.variables[i].variable.getControl()
    if control != nil:
      let debug = control.getComponent(DebugComponent)
      if debug != nil:
        let target = self.variables[i].variable.getVariable()
        if target != nil:
          discard debug.getDescription()
          discard target[].toString(LayoutVariableStringType(2))
    inc i

proc clear(self: LayoutVariables) {.impl: "layoutvariables_clear".} = self.variables.setLen(0)

proc add(self: LayoutVariables, control: UIControl) {.impl: "layoutvariables_add".} =
  let layout = control.getComponent(LayoutComponent)
  if layout != nil:
    for variableType in allLayoutVariableTypes:
      if layout.getVariable(LayoutVariableType(variableType)) != nil:
        var reference: VariableRef
        construct(reference, control, LayoutVariableType(variableType))
        self.variables.add LayoutVariablesUnsatisfiedVar(variable: reference)
