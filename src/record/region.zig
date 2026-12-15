// Drag deltas are measured from the original rectangle in physical pixels.
// A running encoder can move its source but never change its dimensions.
const std = @import("std");
const types = @import("../platform/platform.zig");
const Rect = types.Rect;
const Bar = @import("session.zig").Bar;

// A hidden border reappears for the duration of a pan. Only the initial
// selection has resize handles, even when the encoder is paused.
pub const Guide = enum(i32) { hidden, editable, waiting, recording, paused };

pub fn guide(bar: *const Bar, border: bool, panning: bool) Guide {
    if (!border and !panning and bar.phase != .idle) return .hidden;
    return switch (bar.phase) {
        .countdown, .preparing => .waiting,
        .recording, .recovering => .recording,
        .paused => .paused,
        .finalizing => .hidden,
        .idle => .editable,
    };
}

const left = 1;
const top = 2;
const right = 4;
const bottom = 8;
const move = left | top | right | bottom;

pub fn dimensions(width: i32, height: i32, gif: bool) types.Size {
    // NV12 requires even dimensions. GIF keeps the last row and column.
    const mask: i32 = if (gif) -1 else -2;
    return .{ .width = width & mask, .height = height & mask };
}

pub fn drag(bar: *const Bar, start: Rect, screen: Rect, edges: i32, dx: i32, dy: i32) Rect {
    if (bar.phase == .finalizing or start.is_empty() or screen.width() < start.width() or screen.height() < start.height()) return start;
    if (edges == move) {
        const x = std.math.clamp(dx, screen.left - start.left, screen.right - start.right);
        const y = std.math.clamp(dy, screen.top - start.top, screen.bottom - start.bottom);
        return .{ .left = start.left + x, .right = start.right + x, .top = start.top + y, .bottom = start.bottom + y };
    }
    if (bar.phase != .idle) return start;
    var r = start;
    if (edges & left != 0) r.left = std.math.clamp(start.left +| dx, screen.left, @max(screen.left, start.right - 32));
    if (edges & right != 0) r.right = std.math.clamp(start.right +| dx, @min(screen.right, start.left + 32), screen.right);
    if (edges & top != 0) r.top = std.math.clamp(start.top +| dy, screen.top, @max(screen.top, start.bottom - 32));
    if (edges & bottom != 0) r.bottom = std.math.clamp(start.bottom +| dy, @min(screen.bottom, start.top + 32), screen.bottom);
    return r;
}
