import api
import game/components/componentstypes

proc constructQueue(self: var MPMCQueue[proc () {.closure, raises: [].}]) {.impl: "mpmcqueue_constructQueue".} =
  construct[proc () {.closure, raises: [].}](self)

proc destruct(self: var MPMCQueue[proc () {.closure, raises: [].}]) {.impl: "mpmcqueue_destruct".} =
  destruct[proc () {.closure, raises: [].}](self)

proc push(self: var MPMCQueue[proc () {.closure, raises: [].}], v: proc () {.closure, raises: [].}) {.impl: "mpmcqueue_push".} =
  push[proc () {.closure, raises: [].}](self, v)

proc pop(self: var MPMCQueue[proc () {.closure, raises: [].}], dest: var proc () {.closure, raises: [].}): bool {.impl: "mpmcqueue_pop".} =
  pop[proc () {.closure, raises: [].}](self, dest)

proc moveAssign(dest: var AutomationQueuedCommand, src: var AutomationQueuedCommand) =
  dest.origin = move(src.origin)
  assign(dest.json, src.json)

proc constructQueue(self: var MPMCQueue[AutomationQueuedCommand]) {.impl: "mpmcqueue_constructQueueV2".} =
  construct[AutomationQueuedCommand](self)

proc pop(self: var MPMCQueue[AutomationQueuedCommand], dest: var AutomationQueuedCommand): bool {.impl: "mpmcqueue_popV2".} =
  pop[AutomationQueuedCommand](self, dest)
