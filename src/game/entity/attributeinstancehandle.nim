import api

proc getInstance(self: AttributeInstanceHandle): AttributeInstance {.impl: "attributeinstancehandle_getInstance".} =
  self.map[].getInstance(self.name)

proc getMutableInstance(self: AttributeInstanceHandle): AttributeInstance {.impl: "attributeinstancehandle_getMutableInstance".} =
  self.map[].getMutableInstance(self.name)
