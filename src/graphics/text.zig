const std = @import("std");
const draw = @import("draw.zig");
const types = @import("../platform/platform.zig");

// Rasterize UTF-8 text via the platform font callback and blit with SIMD blend.
pub fn render_native_text(
    dst: *const draw.Surface,
    platform_opt: ?*const types.Platform,
    x: i32,
    y: i32,
    pixel_size: f32,
    bold: bool,
    text: []const u8,
    color_rgb: u32,
    alpha: u8,
    centered: bool,
) void {
    const font = types.Font{ .pixel_size = pixel_size, .bold = bold };
    render_styled_text(dst, platform_opt, x, y, &font, .{}, text, color_rgb, alpha, centered, .{});
}

pub const TextEffects = struct { shadow: i32 = 0, radius: i32 = 0, color: u32 = 0 };

pub fn render_styled_text(
    dst: *const draw.Surface,
    platform_opt: ?*const types.Platform,
    x: i32,
    y: i32,
    font: *const types.Font,
    measured: types.Size,
    text: []const u8,
    color_rgb: u32,
    alpha: u8,
    centered: bool,
    effects: TextEffects,
) void {
    const plat = platform_opt orelse return;
    const measure_fn = plat.text_measure orelse return;
    const raster_fn = plat.text_rasterize orelse return;
    if (text.len == 0) return;

    const sz = if (measured.width > 0 and measured.height > 0) measured else measure_fn(plat.context, font, text.ptr, text.len);
    if (sz.width <= 0 or sz.height <= 0) return;

    const w_u: usize = @intCast(@min(sz.width, @max(1, if (centered) dst.extent().width() else dst.extent().right - x + effects.radius)));
    const h_u: usize = @intCast(if (centered) @min(sz.height, dst.extent().height()) else sz.height);
    if (w_u > 32768 or h_u > 4096) return;
    const draw_x = if (centered) x - @divTrunc(@as(i32, @intCast(w_u)), 2) else x;
    const draw_y = if (centered) y - @divTrunc(@as(i32, @intCast(h_u)), 2) else y;
    const width: i32 = @intCast(w_u);
    const height: i32 = @intCast(h_u);
    const pad = effects.radius + effects.shadow;
    if (draw_x >= dst.clip.right + pad or draw_x + width + pad <= dst.clip.left or
        draw_y >= dst.clip.bottom + pad or draw_y + height + pad <= dst.clip.top) return;
    var local: [128 * 64]u8 = undefined;
    const count = w_u * h_u;
    const mask = if (count <= local.len) local[0..count] else std.heap.c_allocator.alloc(u8, count) catch return;
    defer if (count > local.len) std.heap.c_allocator.free(mask);
    @memset(mask, 0);

    raster_fn(plat.context, font, text.ptr, text.len, mask.ptr, @intCast(w_u), @intCast(h_u), @intCast(w_u));
    if (effects.shadow > 0) {
        const offset = effects.shadow + effects.radius;
        draw.draw_alpha_mask(dst, draw_x + offset, draw_y + offset, mask.ptr, width, height, width, 0, 170);
    }
    if (effects.radius > 0) draw.draw_text_outline(dst, draw_x, draw_y, mask.ptr, width, height, effects.radius, effects.color, alpha);
    draw.draw_alpha_mask(dst, draw_x, draw_y, mask.ptr, width, height, width, color_rgb, alpha);
}
