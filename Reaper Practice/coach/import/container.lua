-- Opens the wrappers around a Guitar Pro score: the zip of version 7 and 8 (.gp) and
-- the packed container of version 6 (.gpx). Both hold a score.gpif, which is XML.
local C = {}
local byte, char, unpack, concat = string.byte, string.char, string.unpack, table.concat
local LIMIT = 64*1024*1024                                -- no real score comes near this

local function text(out, n)
  local parts = {}
  for i = 1, n, 4096 do parts[#parts+1] = char(table.unpack(out, i, math.min(n, i+4095))) end
  return concat(parts)
end
-- Collects bytes and lets a copy reach back into what was already written.
local function sink()
  local out, n = {}, 0
  local o = {}
  function o.put(b) n = n+1 if n > LIMIT then error("too large") end out[n] = b end
  function o.copy(back, count)
    if back < 1 or back > n then error("damaged data") end
    for _ = 1, count do o.put(out[n+1-back]) end
  end
  function o.text() return text(out, n) end
  return o
end

---------------------------------------------------------------- zip (deflate)

local function huffman(lengths, first, count)
  local counts, offsets, symbols = {}, {}, {}
  for i = 0, 15 do counts[i] = 0 end
  for i = 0, count-1 do counts[lengths[first+i]] = counts[lengths[first+i]]+1 end
  counts[0] = 0
  offsets[1] = 0
  for i = 1, 14 do offsets[i+1] = offsets[i]+counts[i] end
  for i = 0, count-1 do
    local l = lengths[first+i]
    if l > 0 then symbols[offsets[l]] = i offsets[l] = offsets[l]+1 end
  end
  return {counts=counts, symbols=symbols}
end

local lengthBase = {3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258}
local lengthMore = {0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0}
local backBase = {1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577}
local backMore = {0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13}
local codeOrder = {16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15}

function C.inflate(data)
  local at, hold, have = 1, 0, 0
  local out = sink()
  local function bits(n)
    while have < n do
      local b = byte(data, at)
      if not b then error("damaged data") end
      hold, at, have = hold|b<<have, at+1, have+8
    end
    local v = hold&((1<<n)-1)
    hold, have = hold>>n, have-n
    return v
  end
  local function symbol(h)
    local code, first, index = 0, 0, 0
    for l = 1, 15 do
      code = code|bits(1)
      local count = h.counts[l]
      if code-count < first then return h.symbols[index+code-first] end
      index, first = index+count, (first+count)<<1
      code = code<<1
    end
    error("damaged data")
  end
  local plain, plainBack
  repeat
    local last, kind = bits(1), bits(2)
    if kind == 0 then
      hold, have = 0, 0                                    -- whole bytes only: nothing is held past this byte
      local size = unpack("<I2", data, at)
      at = at+4
      for i = at, at+size-1 do out.put(byte(data, i) or error("damaged data")) end
      at = at+size
    elseif kind == 3 then error("damaged data")
    else
      local codes, backs
      if kind == 1 then
        if not plain then
          local l = {}
          for i = 0, 287 do l[i] = i < 144 and 8 or i < 256 and 9 or i < 280 and 7 or 8 end
          plain = huffman(l, 0, 288)
          for i = 0, 29 do l[i] = 5 end
          plainBack = huffman(l, 0, 30)
        end
        codes, backs = plain, plainBack
      else
        local nl, nb, nc = bits(5)+257, bits(5)+1, bits(4)+4
        local l = {}
        for i = 0, 18 do l[i] = 0 end
        for i = 1, nc do l[codeOrder[i]] = bits(3) end
        local meta = huffman(l, 0, 19)
        l = {}
        local i = 0
        while i < nl+nb do
          local s = symbol(meta)
          if s < 16 then l[i] = s i = i+1
          else
            local value, times = 0
            if s == 16 then value, times = l[i-1] or error("damaged data"), 3+bits(2)
            elseif s == 17 then times = 3+bits(3) else times = 11+bits(7) end
            for _ = 1, times do l[i] = value i = i+1 end
          end
        end
        codes, backs = huffman(l, 0, nl), huffman(l, nl, nb)
      end
      while true do
        local s = symbol(codes)
        if s < 256 then out.put(s)
        elseif s == 256 then break
        else
          s = s-256
          local count = lengthBase[s]+bits(lengthMore[s])
          local d = symbol(backs)+1
          out.copy(backBase[d]+bits(backMore[d]), count)
        end
      end
    end
  until last == 1
  return out.text()
end

local crcs = {}
for i = 0, 255 do
  local c = i
  for _ = 1, 8 do c = c&1 == 1 and 0xEDB88320~c>>1 or c>>1 end
  crcs[i] = c
end
local function crc(s)
  local c = 0xFFFFFFFF
  for i = 1, #s, 4096 do
    for _, b in ipairs({byte(s, i, i+4095)}) do c = crcs[(c~b)&255]~c>>8 end
  end
  return c~0xFFFFFFFF
end

local function unzip(data, wanted)
  local tail = math.max(1, #data-65600)
  local at
  local from = tail
  while true do                                           -- the last end-of-directory record
    local p = data:find("PK\5\6", from, true)
    if not p then break end
    at, from = p, p+1
  end
  if not at then return end
  local count, _, dir = unpack("<I2I4I4", data, at+10)
  local p = dir+1
  for _ = 1, count do
    if data:sub(p, p+3) ~= "PK\1\2" then return end
    local method = unpack("<I2", data, p+10)
    local packed = unpack("<I4", data, p+20)
    local nameLen, extra, comment = unpack("<I2I2I2", data, p+28)
    local start = unpack("<I4", data, p+42)+1
    local name = data:sub(p+46, p+45+nameLen)
    if name:lower():gsub("\\", "/"):match(wanted) then
      local n, e = unpack("<I2I2", data, start+26)
      local body = data:sub(start+30+n+e, start+29+n+e+packed)
      if method ~= 0 and method ~= 8 then error("a kind of zip this can't open") end
      if method == 8 then body = C.inflate(body) end
      if crc(body) ~= unpack("<I4", data, p+16) then error("damaged data") end
      return body
    end
    p = p+46+nameLen+extra+comment
  end
end

---------------------------------------------------------------- Guitar Pro 6

local mirror = {}                                         -- a byte with its bits in the other order
for i = 0, 255 do
  local v = 0
  for k = 0, 7 do v = v|(i>>k&1)<<(7-k) end
  mirror[i] = v
end
local function unpackBCFZ(data)
  local want = unpack("<I4", data, 5)
  if want > LIMIT then error("too large") end
  local at, total = 9, #data
  local hold, have = 0, 0                                 -- bits come highest first. have counts those not used yet
  local spare = 0                                         -- made-up bits after the end of the data
  local out, n = {}, 0
  while n < want do
    while have < 49 do                                    -- the longest step takes 35
      local b = byte(data, at)
      if not b then b, spare = 0, spare+8 end
      hold, have, at = hold<<8|b, have+8, at+1
    end
    if hold>>(have-1)&1 == 1 then                         -- a copy of what came before
      local bits = hold>>(have-5)&15
      have = have-5-bits
      local back = hold>>have&((1<<bits)-1)
      have = have-bits
      local count = hold>>have&((1<<bits)-1)
      if have < spare then break end
      -- both numbers are stored lowest bit first
      back = (mirror[back&255]<<8|mirror[back>>8])>>(16-bits)
      count = (mirror[count&255]<<8|mirror[count>>8])>>(16-bits)
      if back < 1 or back > n then error("damaged data") end
      if count > back then count = back end
      table.move(out, n-back+1, n-back+count, n+1)
      n = n+count
    else
      have = have-3
      local two = hold>>have&3
      for _ = 1, two>>1|(two&1)<<1 do
        have = have-8
        if have < spare then break end
        n = n+1
        out[n] = hold>>have&255
      end
    end
    if have < spare then break end
  end
  if n < want-8 then error("the file ends too early") end -- some files count a byte or two more
  return text(out, n)
end

-- The unpacked container is a small disk with sectors of 4096 bytes. Sectors of kind 2 are files:
-- name, size and a list of the sectors with the data. A long list goes on in a sector of kind 3.
local function fromBCFS(disk, wanted)
  local SECTOR = 4096
  local base = 5                                          -- offsets count from after the "BCFS"
  for sector = 1, #disk//SECTOR do
    local p = base+sector*SECTOR
    if p+147 > #disk then break end
    if unpack("<I4", disk, p) == 2 then
      local name = disk:sub(p+4, p+130):match("^[^%z]*")
      if name:lower():match(wanted) then
        local size = unpack("<I4", disk, p+140)
        local parts, more, seen = {}, unpack("<I4", disk, p+144), {}
        local at, stop = p+148, p+SECTOR
        while at+3 <= #disk do
          local s = at < stop and unpack("<I4", disk, at) or 0
          if s > 0 then
            parts[#parts+1] = disk:sub(base+s*SECTOR, base+s*SECTOR+SECTOR-1)
            at = at+4
          else
            if more == 0 or seen[more] or base+more*SECTOR+7 > #disk then break end
            seen[more] = true
            at, stop = base+more*SECTOR+8, base+(more+1)*SECTOR
            more = unpack("<I4", disk, at-4)
          end
        end
        local whole = concat(parts)
        if #whole < size then error("the file ends too early") end
        return whole:sub(1, size)
      end
    end
  end
end

-- Returns the score as XML text, or nil when the data is not one of these containers.
function C.gpif(data)
  local head = data:sub(1, 4)
  local wanted = "score%.gpif$"
  if head == "PK\3\4" then return unzip(data, wanted) end
  if head == "BCFZ" then data = unpackBCFZ(data) head = data:sub(1, 4) end
  if head == "BCFS" then return fromBCFS(data, wanted) end
  if data:find("<GPIF", 1, true) then return data end
end

return C
