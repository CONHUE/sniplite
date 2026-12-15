const draw = @import("../../graphics/draw.zig");
const icons = @import("../icons.zig");
const Rect = @import("../../platform/platform.zig").Rect;
const float = @import("../metrics.zig").float;

pub fn icon(s: *const draw.Surface, r: Rect, size: f32, id: icons.IconKind, ink: u32) void {
    icons.draw_icon(s, id, (float(r.left + r.right) - size) * 0.5, (float(r.top + r.bottom) - size) * 0.5, size, ink, 255);
}

pub const Button = struct {
    inset: i32 = 0,
    radius: f32 = 0,

    pub inline fn paint(self: Button, s: *const draw.Surface, bounds: Rect, bg: ?u32) Rect {
        const face = bounds.inflate(-self.inset);
        if (bg) |rgb| {
            if (self.radius == 0)
                draw.fill_rect(s, face, rgb)
            else
                draw.fill_rounded_rect(s, face, self.radius, rgb, 255);
        }
        return face;
    }
};
