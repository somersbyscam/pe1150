import api
import gfxmodelstypes

proc construct(self: var GeometryPtr) {.impl: "geometryptr_construct".} =
  self.group = nil
  self.geometry = nil

proc construct(self: var GeometryPtr, group: GeometryGroup, geometry: Geometry) {.impl: "geometryptr_constructV2".} =
  self.group = group
  self.geometry = geometry
  group.addRef(self)

proc onGroupReloaded(self: var GeometryPtr) {.impl: "geometryptr_onGroupReloaded".} =
  discard

proc construct(self: var GeometryPtr, other: var GeometryPtr) {.impl: "geometryptr_constructV3".} =
  self.group = other.group
  self.geometry = other.geometry
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.geometry = nil
  if self.group != nil:
    self.group.addRef(self)

proc move(self: var GeometryPtr, other: var GeometryPtr): var GeometryPtr {.impl: "geometryptr_move".} =
  self.group = other.group
  self.geometry = other.geometry
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.geometry = nil
  if self.group != nil:
    self.group.addRef(self)
  self

proc assign(self: var GeometryPtr, other: var GeometryPtr): var GeometryPtr {.impl: "geometryptr_assign".} =
  self.group = other.group
  self.geometry = other.geometry
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.geometry = nil
  if self.group != nil:
    self.group.addRef(self)
  self

proc construct2(self: var GeometryPtr, other: GeometryPtr) {.impl: "geometryptr_construct2".} =
  self.group = other.group
  self.geometry = other.geometry
  if self.group != nil:
    self.group.addRef(self)

proc assign2(self: var GeometryPtr, other: GeometryPtr): var GeometryPtr {.impl: "geometryptr_assign2".} =
  if self.group != nil:
    self.group.removeRef(self)
    self.group = nil
  self.geometry = nil
  self.group = other.group
  self.geometry = other.geometry
  if self.group != nil:
    self.group.addRef(self)
  self

proc deref(self: var GeometryPtr) {.impl: "geometryptr_deref".} =
  if self.group != nil:
    self.group.removeRef(self)
    self.group = nil
  self.geometry = nil

proc destruct(self: var GeometryPtr) {.impl: "geometryptr_destruct".} =
  if self.group != nil:
    self.group.removeRef(self)
    self.group = nil
  self.geometry = nil
