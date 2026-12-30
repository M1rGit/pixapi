local pixapi = {
    blit_buffer = {},
    virtual_buffer = {},
    monitor = {},
    params = {
        rs = { w = 0, h = 0 },
        vs = { w = 0, h = 0 }
    },
    colors = {
        default = "f",
        background = colors.black
    }
}

function pixapi:perh_initial(mode)
    if mode == "auto" then
        self.monitor = peripheral.find("monitor")
    else
        self.monitor = peripheral.wrap(mode)
    end
end

-- calculates the dimensions of the virtual monitor
-- a virtual monitor stores virtual pixels for rendering
function pixapi:calculate_params()
    local w, h = self.monitor.getSize()
    self.params.rs.w = w
    if h % 2 == 0 then
        self.params.rs.h = h
    else
        self.params.rs.h = h - 1
    end
    self.params.vs.w = self.params.rs.w
    self.params.vs.h = self.params.rs.h / 2 * 3
end

-- generates an empty virtual monitor and a buffer for rendering
function pixapi:gen_canvas()
    for i = 1, self.params.vs.h do
        self.virtual_buffer[i] = {}
        for ii = 1, self.params.vs.w do
            self.virtual_buffer[i][ii] = { color = self.colors.default }
        end
    end
    for i = 1, self.params.rs.h do
        self.blit_buffer[i] = {}
        for ii = 1, self.params.rs.w do
            self.blit_buffer[i][ii] = {}
        end
    end
end

-- translates virtual pixels into real ones for rendering
function pixapi:convert_virtual_to_blit()
    local steps = self.params.vs.h / 3
    for i = 1, steps do
        for j = 1, self.params.vs.w do
            local up = self.virtual_buffer[i * 3 - 2][j]
            local mp = self.virtual_buffer[i * 3 - 1][j]
            local dp = self.virtual_buffer[i * 3][j]
            local group = {
                up = {
                    s = "\143", -- \143 square
                    sc = up.color,
                    bc = mp.color
                },
                down = {
                    s = "\131", -- \131 line
                    sc = mp.color,
                    bc = dp.color
                }
            }
            self.blit_buffer[i * 2 - 1][j] = group.up
            self.blit_buffer[i * 2][j] = group.down
        end
    end
end

-- renders an image of pixels
function pixapi:render()
    pixapi:convert_virtual_to_blit()
    local step = 0
    for _, ii in pairs(self.blit_buffer) do
        local str = {
            s = "",
            sc = "",
            bc = ""
        }
        for _, jj in pairs(ii) do
            str.s = str.s .. jj.s
            str.sc = str.sc .. jj.sc
            str.bc = str.bc .. jj.bc
        end
        step = step + 1
        self.monitor.setCursorPos(1, step)
        self.monitor.blit(str.s, str.sc, str.bc)
    end
end

-- adds a pixel at the specified coordinates to the virtual monitor
function pixapi:set_pixel(rx, ry, color)
    local x = math.floor(rx)
    local y = math.floor(ry)
    if x <= self.params.vs.w and x > 0 and y <= self.params.vs.h and y > 0 then
        self.virtual_buffer[y][x] = {
            color = color
        }
    end
end

-- removes a pixel from the virtual monitor
function pixapi:clear_pixel(rx, ry)
    local x = math.floor(rx)
    local y = math.floor(ry)
    if x <= self.params.vs.w and x > 0 and y <= self.params.vs.h and y > 0 then
        self.virtual_buffer[y][x] = { color = self.colors.default }
    end
end

-- clears the virtual and buffer monitors
function pixapi:clear()
    self.virtual_buffer = {}
    self.blit_buffer = {}
    self:gen_canvas()
end

-- initializes the library core
function pixapi:init(mode)
    self:perh_initial(mode)
    self.monitor.setBackgroundColor(self.colors.background)
    self.monitor.clear()
    self:calculate_params()
    self:gen_canvas()
end

return pixapi
