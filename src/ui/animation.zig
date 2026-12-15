const draw = @import("../graphics/draw.zig");
const pixel = @import("../graphics/pixel.zig");
const types = @import("../platform/platform.zig");

const Rect = types.Rect;

// Compute signed distance to an axis-aligned rounded rectangle (negative = inside).
inline fn sdf_round_rect(px: f32, py: f32, box: Rect, rad: f32) f32 {
    const cx = @as(f32, @floatFromInt(box.left + box.right)) * 0.5;
    const cy = @as(f32, @floatFromInt(box.top + box.bottom)) * 0.5;
    const hw = @max(@as(f32, @floatFromInt(box.width())) * 0.5 - rad, 0.0);
    const hh = @max(@as(f32, @floatFromInt(box.height())) * 0.5 - rad, 0.0);
    const dx = @max(@abs(px - cx) - hw, 0.0);
    const dy = @max(@abs(py - cy) - hh, 0.0);
    return @sqrt(dx * dx + dy * dy) - rad;
}

// Draw an anti-aliased clipped ink ripple circle inside a rounded button box (ripple.c).
pub fn draw_clipped_ripple(
    surf: *const draw.Surface,
    box: Rect,
    inset: i32,
    corner_radius: f32,
    cx: f32,
    cy: f32,
    radius: f32,
    color_rgb: u32,
    alpha: u8,
) void {
    if (alpha == 0 or radius <= 0.5) return;
    const inner = (Rect{
        .left = box.left + inset,
        .top = box.top + inset,
        .right = box.right - inset,
        .bottom = box.bottom - inset,
    }).intersect(surf.clip);
    if (inner.is_empty()) return;

    const rbox = (Rect{
        .left = @max(inner.left, @as(i32, @intFromFloat(@floor(cx - radius - 1.0)))),
        .top = @max(inner.top, @as(i32, @intFromFloat(@floor(cy - radius - 1.0)))),
        .right = @min(inner.right, @as(i32, @intFromFloat(@ceil(cx + radius + 1.0)))),
        .bottom = @min(inner.bottom, @as(i32, @intFromFloat(@ceil(cy + radius + 1.0)))),
    });
    if (rbox.is_empty()) return;

    const span_w: usize = @min(@as(usize, @intCast(rbox.right - rbox.left)), 4096);
    var cov_buf: [4096]u8 = undefined;
    const rad = @min(corner_radius, @as(f32, @floatFromInt(@min(inner.width(), inner.height()))) * 0.5);

    var y: i32 = rbox.top;
    while (y < rbox.bottom) : (y += 1) {
        const py = @as(f32, @floatFromInt(y)) + 0.5;
        const dy = py - cy;
        for (0..span_w) |i| {
            const px = @as(f32, @floatFromInt(rbox.left + @as(i32, @intCast(i)))) + 0.5;
            const d_rect = sdf_round_rect(px, py, inner, rad);
            if (d_rect >= 0.75) {
                cov_buf[i] = 0;
                continue;
            }
            const dx = px - cx;
            const d_circ = @sqrt(dx * dx + dy * dy) - radius;
            const d = @max(d_rect, d_circ);
            if (d <= -0.5) {
                cov_buf[i] = 255;
            } else if (d >= 0.5) {
                cov_buf[i] = 0;
            } else {
                cov_buf[i] = @intFromFloat(@round((0.5 - d) * 255.0));
            }
        }
        pixel.blend_mask_span(surf.pixel_ptr(rbox.left, y), &cov_buf, span_w, color_rgb, alpha);
    }
}
