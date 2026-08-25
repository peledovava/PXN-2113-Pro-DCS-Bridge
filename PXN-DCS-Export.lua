-- PXN-2113 Pro DCS Bridge - 1.0 Experimental
-- Sends ownship telemetry only to localhost (127.0.0.1).

local pxn_old_start = LuaExportStart
local pxn_old_after = LuaExportAfterNextFrame
local pxn_old_stop = LuaExportStop
local pxn_udp = nil
local pxn_next_send = 0
local pxn_last_model_time = 0

local function pxn_start()
    pxn_next_send = 0
    pxn_last_model_time = 0
    if lfs and lfs.currentdir then
        package.path = package.path .. ";" .. lfs.currentdir() .. "/LuaSocket/?.lua"
        package.cpath = package.cpath .. ";" .. lfs.currentdir() .. "/LuaSocket/?.dll"
    end
    local ok, socket = pcall(require, "socket")
    if not ok or not socket then return end
    pxn_udp = socket.udp()
    if pxn_udp then
        pxn_udp:settimeout(0)
        pxn_udp:setpeername("127.0.0.1", 34321)
    end
end

function LuaExportStart()
    if pxn_old_start then pcall(pxn_old_start) end
    pcall(pxn_start)
end

local function pxn_send()
    if not pxn_udp then return end
    local t = LoGetModelTime and LoGetModelTime() or 0
    -- LoGetModelTime pode voltar a zero quando uma nova missao e carregada.
    if t < pxn_last_model_time then pxn_next_send = 0 end
    pxn_last_model_time = t
    if t < pxn_next_send then return end
    pxn_next_send = t + 0.05

    local gx, gy, gz = 0, 0, 0
    local acceleration_available = 0
    local ok_a, a = pcall(LoGetAccelerationUnits)
    if ok_a and a then
        gx, gy, gz = a.x or 0, a.y or 0, a.z or 0
        acceleration_available = 1
    end

    -- -1 significa que a aeronave/servidor nao forneceu a contagem.
    local cannon_shells = -1
    local payload_available = 0
    local ok_p, payload = pcall(LoGetPayloadInfo)
    if ok_p and payload then
        payload_available = 1
        if payload.Cannon and payload.Cannon.shells ~= nil then
            cannon_shells = tonumber(payload.Cannon.shells) or -1
        end
    end

    pxn_udp:send(string.format("%.3f,%.3f,%.3f,%d,%d,%d",
        gx, gy, gz, cannon_shells, acceleration_available, payload_available))
end

function LuaExportAfterNextFrame()
    if pxn_old_after then pcall(pxn_old_after) end
    pcall(pxn_send)
end

function LuaExportStop()
    if pxn_udp then pcall(function() pxn_udp:send("STOP") end) end
    if pxn_udp then pcall(function() pxn_udp:close() end) end
    pxn_udp = nil
    pxn_next_send = 0
    pxn_last_model_time = 0
    if pxn_old_stop then pcall(pxn_old_stop) end
end
