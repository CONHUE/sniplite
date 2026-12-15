// The fixed tile is shared by the magnifier, live sampling and color copy.
const types = @import("../platform/platform.zig");
const Rect = types.Rect;

pub const Picker = struct {
    click: enum { idle, held, released } = .idle,
    tile: [25 * 19]u32 = @splat(0),
    ready: bool = false,
    copied: [24]u8 = undefined,
    length: usize = 0,
    until: f64 = 0,

    // The sampled tile uses local pixel coordinates. Keep the desktop point
    // intact on failure so CPU fallback samples the same pixel.
    pub fn sample(self: *Picker, platform: *const types.Platform, index: i32, d: *const types.Display, live: bool, point: *types.Point) ?types.Display {
        if (live or
            (d.pixels_bgra == null and d.native_texture != null))
        {
            if (platform.picker_sample) |read| {
                const tile = Rect{
                    .left = @max(0, point.x - 12),
                    .right = @min(d.pixel_width, point.x + 13),
                    .top = @max(0, point.y - 9),
                    .bottom = @min(d.pixel_height, point.y + 10),
                };
                if (self.ready or read(platform.context, index, tile, &self.tile)) {
                    self.ready = false;
                    point.x -= tile.left;
                    point.y -= tile.top;
                    return .{ .pixels_bgra = &self.tile, .stride_pixels = tile.width(), .pixel_width = tile.width(), .pixel_height = tile.height() };
                }
            }
        }
        return null;
    }

    pub fn confirm(self: *Picker, platform: *const types.Platform, text: []const u8) void {
        const clock = platform.now_ms orelse return;
        @memcpy(self.copied[0..text.len], text);
        self.length = text.len;
        self.until = clock(platform.context) + 950;
    }

    pub fn feedback(self: *Picker, platform: *const types.Platform) []const u8 {
        if (self.length != 0) {
            if (platform.now_ms) |clock| {
                if (clock(platform.context) < self.until) return self.copied[0..self.length];
            }
            self.length = 0;
        }
        return "";
    }
};
