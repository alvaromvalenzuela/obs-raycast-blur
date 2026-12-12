local obs = obslua
local ffi = require("ffi")
ffi.cdef[[
typedef struct { long left, top, right, bottom; } RBRect;
typedef int (__stdcall *RBEnumProc)(void *, intptr_t);
int __stdcall EnumWindows(RBEnumProc, intptr_t);
int __stdcall IsWindowVisible(void *);
int __stdcall IsIconic(void *);
unsigned long __stdcall GetWindowThreadProcessId(void *, unsigned long *);
unsigned int __stdcall GetDpiForWindow(void *);
int __stdcall GetWindowRect(void *, RBRect *);
long __stdcall DwmGetWindowAttribute(void *, unsigned long, void *, unsigned long);
void * __stdcall OpenProcess(unsigned long, int, unsigned long);
int __stdcall QueryFullProcessImageNameW(void *, unsigned long, uint16_t *, unsigned long *);
int __stdcall CloseHandle(void *);
]]
local user = ffi.load("user32")
local kernel = ffi.load("kernel32")
local dwm = ffi.load("dwmapi")
local pid = ffi.new("unsigned long[1]")
local length = ffi.new("unsigned long[1]")
local path = ffi.new("uint16_t[32768]")
local rect = ffi.new("RBRect[1]")
local cloaked = ffi.new("unsigned long[1]")
local process_cache = {}
local windows = {}
local elapsed = 0

local function is_raycast(id)
    if process_cache[id] ~= nil then return process_cache[id] end
    local handle = kernel.OpenProcess(0x1000, 0, id)
    if handle == nil then return false end
    length[0] = 32768
    local ok = kernel.QueryFullProcessImageNameW(handle, 0, path, length)
    kernel.CloseHandle(handle)
    local matches = false
    if ok ~= 0 then
        local suffix = "\\raycast.exe"
        local offset = tonumber(length[0]) - #suffix
        matches = offset >= 0
        for i = 1, #suffix do
            if not matches then break end
            local c = path[offset + i - 1]
            if c >= 65 and c <= 90 then c = c + 32 end
            matches = c == suffix:byte(i)
        end
    end
    process_cache[id] = matches
    return matches
end

local function visit(hwnd)
    if user.IsWindowVisible(hwnd) == 0 or user.IsIconic(hwnd) ~= 0 then return 1 end
    user.GetWindowThreadProcessId(hwnd, pid)
    if not is_raycast(tonumber(pid[0])) then return 1 end
    if dwm.DwmGetWindowAttribute(hwnd, 14, cloaked, 4) == 0 and cloaked[0] ~= 0 then return 1 end
    if dwm.DwmGetWindowAttribute(hwnd, 9, rect, ffi.sizeof(rect)) ~= 0
        and user.GetWindowRect(hwnd, rect) == 0 then return 1 end
    local r = rect[0]
    if r.right > r.left and r.bottom > r.top then
        table.insert(windows, {r.left, r.top, r.right, r.bottom, tonumber(user.GetDpiForWindow(hwnd)) / 96})
    end
    return 1
end
local callback = ffi.cast("RBEnumProc", visit)
local function poll(seconds)
    windows = {}
    elapsed = elapsed + seconds
    if elapsed >= 1 then
        process_cache = {}
        elapsed = 0
    end
    user.EnumWindows(callback, 0)
end
require("jit").off(poll, true)

local spanish = obs.obs_get_locale():sub(1, 2) == "es"
local labels = spanish and {
    name = "Privacidad de Raycast",
    header = "Franja superior visible (px a 100 %)",
    radius = "Radio de desenfoque (px a 100 %)",
    origin_x = "Origen X del monitor (px físicos)",
    origin_y = "Origen Y del monitor (px físicos)",
    description = "Añade Privacidad de Raycast a los filtros de una captura de pantalla. Ajusta la franja visible desde las propiedades del filtro.",
    load_error = "No se pudo cargar raycast.effect",
} or {
    name = "Raycast Privacy",
    header = "Visible Header Height (px at 100% scaling)",
    radius = "Blur Radius (px at 100% scaling)",
    origin_x = "Monitor X Origin (physical pixels)",
    origin_y = "Monitor Y Origin (physical pixels)",
    description = "Add Raycast Privacy to a Display Capture source under Effect Filters. Adjust Visible Header Height in the filter properties.",
    load_error = "Could not load raycast.effect",
}

local filter = {
    id = "raycast_results_blur", type = obs.OBS_SOURCE_TYPE_FILTER,
    output_flags = obs.OBS_SOURCE_VIDEO,
    get_name = function() return labels.name end
}

local default_header = 56

function filter.get_defaults(s)
    obs.obs_data_set_default_int(s, "header", default_header)
    obs.obs_data_set_default_int(s, "radius", 32)
end

function filter.get_properties()
    local p = obs.obs_properties_create()
    obs.obs_properties_add_int_slider(p, "header", labels.header, 0, 120, 1)
    obs.obs_properties_add_int_slider(p, "radius", labels.radius, 8, 80, 1)
    obs.obs_properties_add_int(p, "origin_x", labels.origin_x, -65536, 65536, 1)
    obs.obs_properties_add_int(p, "origin_y", labels.origin_y, -65536, 65536, 1)
    return p
end

function filter.update(d, s)
    for _, key in ipairs({"header", "radius", "origin_x", "origin_y"}) do
        d[key] = obs.obs_data_get_int(s, key)
    end
end

function filter.create(settings, source)
    -- Older scenes may have saved the previous default as an explicit value.
    if not obs.obs_data_get_bool(settings, "header_calibrated") then
        if obs.obs_data_get_int(settings, "header") == 44 then
            obs.obs_data_set_int(settings, "header", default_header)
        end
        obs.obs_data_set_bool(settings, "header_calibrated", true)
    end
    local d = {source = source, bounds = obs.vec4(), step = obs.vec2(), hold = 0}
    obs.obs_enter_graphics()
    d.effect = obs.gs_effect_create_from_file(script_path() .. "raycast.effect", nil)
    if d.effect then
        d.bounds_param = obs.gs_effect_get_param_by_name(d.effect, "bounds")
        d.step_param = obs.gs_effect_get_param_by_name(d.effect, "sample_step")
    end
    obs.obs_leave_graphics()
    if not d.effect then error(labels.load_error) end
    filter.update(d, settings)
    return d
end

function filter.destroy(d)
    obs.obs_enter_graphics()
    obs.gs_effect_destroy(d.effect)
    obs.obs_leave_graphics()
end

-- OBS registers size callbacks even for Lua filters that omit them.
-- Use base dimensions so querying the parent never re-enters this filter.
function filter.get_width(d)
    local target = obs.obs_filter_get_target(d.source)
    return target and obs.obs_source_get_base_width(target) or 0
end

function filter.get_height(d)
    local target = obs.obs_filter_get_target(d.source)
    return target and obs.obs_source_get_base_height(target) or 0
end

function script_tick(seconds)
    poll(seconds)
end

function filter.video_tick(d, seconds)
    d.hold = math.max(0, d.hold - seconds)
end

function filter.video_render(d)
    local target = obs.obs_filter_get_target(d.source)
    if not target then return end
    local w, h = obs.obs_source_get_base_width(target), obs.obs_source_get_base_height(target)
    if w == 0 or h == 0 then return end
    local left, top, right, bottom, scale = w, h, 0, 0, 1
    for _, r in ipairs(windows) do
        local x1, y1 = r[1] - d.origin_x, r[2] - d.origin_y + math.floor(d.header * r[5])
        local x2, y2 = r[3] - d.origin_x, r[4] - d.origin_y
        if x1 < w and x2 > 0 and y1 < h and y2 > math.max(0, y1) then
            left, top = math.min(left, x1), math.min(top, y1)
            right, bottom = math.max(right, x2), math.max(bottom, y2)
            scale = math.max(scale, r[5])
        end
    end
    if right > left and bottom > top then
        obs.vec4_set(d.bounds, math.max(0,left)/w, math.max(0,top)/h, math.min(w,right)/w, math.min(h,bottom)/h)
        obs.vec2_set(d.step, d.radius * scale / (4*w), d.radius * scale / (4*h))
        d.hold = 0.15
    elseif d.hold <= 0 then
        obs.obs_source_skip_video_filter(d.source)
        return
    end
    if obs.obs_source_process_filter_begin(d.source, obs.GS_RGBA, obs.OBS_NO_DIRECT_RENDERING) then
        obs.gs_effect_set_vec4(d.bounds_param, d.bounds)
        obs.gs_effect_set_vec2(d.step_param, d.step)
        obs.obs_source_process_filter_end(d.source, d.effect, 0, 0)
    end
end

function script_description()
    return labels.description
end
obs.obs_register_source(filter)
