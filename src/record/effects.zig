const draw = @import("../graphics/draw.zig");

// Recording workers draw into their own BGRA frame without touching UI state.
pub export fn snip_core_click_ring(pixels: [*]u32, w: i32, h: i32, x: f32, y: f32, age_ms: f32, scale: f32, right: bool) callconv(.c) void {
    const t = @max(0, @min(age_ms / 360, 1));
    const ease = 1 - (1 - t) * (1 - t);
    const r = (6 + 22 * ease) * scale;
    const weight = 2.2 * scale;
    const color: u32 = if (right) 0xff8c24 else 0x1a8cff;
    const alpha: u8 = @intFromFloat((1 - t) * 225);
    const surf = draw.Surface{ .pixels = pixels, .stride = w, .clip = .{ .right = w, .bottom = h } };
    draw.draw_disc(&surf, x, y, r, color, alpha / 4);
    draw.draw_ellipse(&surf, x, y, r, r, weight, color, alpha);
}
