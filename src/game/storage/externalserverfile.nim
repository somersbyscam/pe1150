import api
import std/strutils

proc untilNul(text: string): string =
  let nul = text.find('\0')
  if nul < 0:
    text
  else:
    text.substr(0, nul - 1)

proc strtolAuto(text: string): int32 =
  proc at(i: int): char =
    if i < text.len: text[i] else: '\0'
  proc digitValue(c: char): int =
    case c
    of '0' .. '9': ord(c) - ord('0')
    of 'a' .. 'z': ord(c) - ord('a') + 10
    of 'A' .. 'Z': ord(c) - ord('A') + 10
    else: 99
  var i = 0
  while at(i) in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  var negative = false
  if at(i) in {'+', '-'}:
    negative = at(i) == '-'
    inc i
  var base = 10
  if at(i) == '0' and at(i + 1) in {'x', 'X'} and digitValue(at(i + 2)) < 16:
    base = 16
    i += 2
  elif at(i) == '0':
    base = 8
  var value = 0'i64
  while digitValue(at(i)) < base:
    value = min(value * base + digitValue(at(i)), 0x80000000'i64)
    inc i
  if negative:
    int32(-value)
  else:
    int32(min(value, int64(high(int32))))

proc parseServerLine(self: var ExternalServerFile, buffer: string) =
  let line = untilNul(buffer)
  if line.len <= 2:
    return
  var parts: seq[string]
  var at = 0
  var atEnd = false
  while not atEnd:
    var token = ""
    let separator = line.find(':', at)
    if separator < 0:
      token = line.substr(at)
      atEnd = true
    else:
      token = line.substr(at, separator - 1)
      at = separator + 1
    var length = token.len
    while length > 0 and token[length - 1] in {' ', '\n', '\r', '\t'}:
      dec length
    token.setLen(length)
    if token.len == 0:
      break
    parts.add(token)
  if parts.len != 4:
    return
  let id = strtolAuto(parts[0])
  let port = strtolAuto(parts[3])
  if id != 0 and port != 0:
    let server = new(ExternalServer)
    construct(server[], id, parts[1], parts[2], port)
    self.servers[id] = server

proc construct(self: var ExternalServerFile, basePath: string) {.impl: "externalserverfile_construct".} =
  self.servers = initHashMap[int32, ref ExternalServer](10)
  self.path = basePath & "/external_servers.txt"

proc load(self: var ExternalServerFile) {.impl: "externalserverfile_load".} =
  self.servers.clear()
  let file = stdioFopen(self.path, "r")
  if file == nil:
    return
  while true:
    var line = ""
    if not stdioFgets(file, 0x80, line):
      break
    self.parseServerLine(line)
  discard stdioFclose(file)

proc save(self: var ExternalServerFile) {.impl: "externalserverfile_save".} =
  let file = stdioFopen(self.path, "w")
  if file == nil:
    return
  for server in self.servers.values:
    let line = $server.id & ":" & untilNul(server.name) & ":" & untilNul(server.address) & ":" &
      $server.port & "\n"
    discard stdioFprintf(file, line)
  discard stdioFclose(file)

proc getExternalServers(self: var ExternalServerFile): ptr HashMap[int32, ref ExternalServer] {.impl: "externalserverfile_getExternalServers".} =
  addr self.servers

proc addServer(self: var ExternalServerFile, name: string, address: string, port: int32): int32 {.impl: "externalserverfile_addServer".} =
  var id = 1'i32
  while true:
    let known = self.servers.getOrDefault(id)
    if known == nil:
      break
    if known.address == address and known.port == port:
      return 0
    inc id
    if 59999 < id:
      break
  let server = new(ExternalServer)
  construct(server[], id, name, address, port)
  self.servers[id] = server
  self.save()
  1

proc editServer(self: var ExternalServerFile, id: int32, name: string, address: string, port: int32) {.impl: "externalserverfile_editServer".} =
  let server = self.servers.getOrDefault(id)
  if server != nil:
    server.name = name
    server.address = address
    server.port = port
  self.save()

proc removeServer(self: var ExternalServerFile, id: int32) {.impl: "externalserverfile_removeServer".} =
  if self.servers.del(id):
    self.save()

proc getServerInfo(self: var ExternalServerFile, id: int32): ExternalServerInfo {.impl: "externalserverfile_getServerInfo".} =
  let server = self.servers.getOrDefault(id)
  if server != nil:
    result = ExternalServerInfo(port: server.port, address: server.address, name: server.name)
