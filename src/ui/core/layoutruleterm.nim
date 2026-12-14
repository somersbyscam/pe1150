import api
import core/util/coreutiltext
import ui/core/uicoretypes

const termKinds = [1'i32, 1, 1, 1, 0, 1, 1, 2, 1, 2, 1, 1, 1, 2, 2, 2, 2, 1, 0]

const termEpsilon = 1.1920928955078125e-07'f32

proc construct(self: var LayoutRuleTerm, variable: VariableRef, factor: float32, termType: LayoutRuleTermType) {.impl: "layoutruleterm_construct".} =
  self.termType = termType
  self.variables[0] = variable
  construct(self.variables[1])
  construct(self.variables[2])
  self.computeFn = nil
  self.factor = factor
  self.constant = 0

proc construct(self: var LayoutRuleTerm, variables: seq[VariableRef], factor: float32, termType: LayoutRuleTermType) {.impl: "layoutruleterm_constructV2".} =
  self.termType = termType
  for i in 0 ..< 3:
    construct(self.variables[i])
  self.computeFn = nil
  self.factor = factor
  self.constant = 0
  for i in 0 ..< min(variables.len, 3):
    self.variables[i] = variables[i]

proc construct(self: var LayoutRuleTerm, variables: seq[VariableRef], compute: proc (a0: array[3, VariableRef]): float32 {.closure, raises: [].}, termType: LayoutRuleTermType) {.impl: "layoutruleterm_constructV3".} =
  self.termType = termType
  for i in 0 ..< 3:
    construct(self.variables[i])
  self.computeFn = compute
  self.factor = 0
  self.constant = 0
  for i in 0 ..< min(variables.len, 3):
    self.variables[i] = variables[i]

proc construct(self: var LayoutRuleTerm, constant: float32, termType: LayoutRuleTermType) {.impl: "layoutruleterm_constructV4".} =
  self.termType = termType
  construct(self.variables[0])
  construct(self.variables[1])
  construct(self.variables[2])
  self.computeFn = nil
  self.factor = 0
  self.constant = constant

proc addDependsOnMeEntriesForInvalidation(self: var LayoutRuleTerm, variable: VariableRef, a1: bool) {.impl: "layoutruleterm_addDependsOnMeEntriesForInvalidation".} =
  for i in 0 ..< 3:
    if self.variables[i].isValid():
      let target = self.variables[i].getVariable()
      if target != nil:
        target[].addDependsOnMeVariable(variable, a1)

proc removeDependsOnMeEntries(self: var LayoutRuleTerm) {.impl: "layoutruleterm_removeDependsOnMeEntries".} =
  for i in 0 ..< 3:
    if self.variables[i].isValid():
      let control = self.variables[i].getControl()
      if control != nil:
        control.markToRemoveDeadDependencies()

proc isZeroTerm(self: LayoutRuleTerm): bool {.impl: "layoutruleterm_isZeroTerm".} =
  let t = cast[uint32](int32(self.termType))
  if t <= 18'u32:
    let kind = termKinds[int(t)]
    if kind == 1:
      if not (abs(self.factor) > termEpsilon):
        return true
      for i in 0 ..< 3:
        if self.variables[i].getControl() != nil:
          return false
      return true
    if kind != 0:
      return false
  result = not (abs(self.constant) >= termEpsilon)

proc gatherDependentVariables(self: LayoutRuleTerm, variables: var seq[VariableRef]) {.impl: "layoutruleterm_gatherDependentVariables".} =
  for i in 0 ..< 3:
    if self.variables[i].isValid():
      variables.add self.variables[i]

proc getFactor(self: LayoutRuleTerm): float32 {.impl: "layoutruleterm_getFactor".} = self.factor

proc getConstant(self: LayoutRuleTerm): float32 {.impl: "layoutruleterm_getConstant".} = self.constant

proc getType(self: LayoutRuleTerm): LayoutRuleTermType {.impl: "layoutruleterm_getType".} = self.termType

proc isSatisfiable(self: LayoutRuleTerm): bool {.impl: "layoutruleterm_isSatisfiable".} =
  for i in 0 ..< 3:
    let target = self.variables[i].getVariable()
    if target != nil and not target[].isSatisfied():
      return false
  result = true

proc compute(self: LayoutRuleTerm): float32 {.impl: "layoutruleterm_compute".} =
  let t = cast[uint32](int32(self.termType))
  var value = self.constant
  if t <= 18'u32:
    let kind = termKinds[int(t)]
    if kind == 2:
      value = self.computeFn(self.variables)
    elif kind == 1:
      value = 0.0'f32
      let first = self.variables[0].getVariable()
      var product = if first == nil: 1.0'f32 else: first[].getValue()
      let second = self.variables[1].getVariable()
      if second != nil:
        product = product * second[].getValue()
      let third = self.variables[2].getVariable()
      if third != nil:
        product = product * third[].getValue()
        value = product * self.factor
      elif second != nil or first != nil:
        value = product * self.factor
    elif kind != 0:
      value = 0.0'f32

  if value != value or zfEq(abs(value), Inf.float32):
    value = 0.0'f32
  result = value

const termNames = ["Parent size relative", "Self size relative", "Child size relative", "Grid child size relative",
  "Absolute", "Anchor from", "Anchor to", "Grid item offset", "Rescaling gGrid item offset", "Grid item size",
  "Stack panel item offset", "Stack panel item parent size", "Stack panel item peer size", "Center grid item",
  "Dynamic grid position", "Dynamic grid dimension", "Fill grid dimension", "Offset delta",
  "Renderable component size override"]

proc toString(self: LayoutRuleTerm): string {.impl: "layoutruleterm_toString".} =
  result = "\t+ "
  let termType = cast[uint32](int32(self.termType))
  if termType < 0x13 and termKinds[termType] != 0:
    if termKinds[termType] == 1:
      result.add streamFloat(self.factor)
      for i in 0 ..< 3:
        if self.variables[i].isValid():
          let variable = self.variables[i].getVariable()
          result.add " * "
          result.add variable[].toString(LayoutVariableStringType(0))
    elif termKinds[termType] == 2:
      result.add "f("
      var first = true
      for i in 0 ..< 3:
        if self.variables[i].isValid():
          if not first:
            result.add ", "
          let variable = self.variables[i].getVariable()
          result.add variable[].toString(LayoutVariableStringType(0))
          first = false
      result.add ")"
  else:
    result.add streamFloat(self.constant)
  result.add " ("
  result.add (if termType < 0x13: termNames[termType] else: "Undefined")
  result.add ')'

proc construct(self: var LayoutRuleTerm, other: LayoutRuleTerm) {.impl: "layoutruleterm_constructV5".} = self = other
