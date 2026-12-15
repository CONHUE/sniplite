const std = @import("std");
const types = @import("../platform/platform.zig");
const Rect = types.Rect;

pub const ResizeHandle = enum(u8) {
    none = 0,
    top_left,
    top,
    top_right,
    right,
    bottom_right,
    bottom,
    bottom_left,
    left,
};

pub fn resize_cursor(h: ResizeHandle, radians: f32) types.Cursor {
    const axes = [_]types.Cursor{ .resize_we, .resize_nwse, .resize_ns, .resize_nesw };
    const step: i32 = @intFromFloat(@round(radians * (4.0 / std.math.pi)));
    return axes[@intCast(@mod(@as(i32, @backingInt(h)) + step, 4))];
}

pub fn resize_box(initial: Rect, handle: ResizeHandle, dx: i32, dy: i32) Rect {
    var r = initial;
    switch (handle) {
        .top_left => {
            r.left += dx;
            r.top += dy;
        },
        .top => r.top += dy,
        .top_right => {
            r.right += dx;
            r.top += dy;
        },
        .right => r.right += dx,
        .bottom_right => {
            r.right += dx;
            r.bottom += dy;
        },
        .bottom => r.bottom += dy,
        .bottom_left => {
            r.left += dx;
            r.bottom += dy;
        },
        .left => r.left += dx,
        .none => {},
    }
    if (r.left > r.right) std.mem.swap(i32, &r.left, &r.right);
    if (r.top > r.bottom) std.mem.swap(i32, &r.top, &r.bottom);
    return r;
}

pub fn hit_handle(r: Rect, x: i32, y: i32, hit: u32, corners_only: bool) ResizeHandle {
    const mx = @divTrunc(r.left + r.right, 2);
    const my = @divTrunc(r.top + r.bottom, 2);

    const near_l = @abs(x - r.left) <= hit;
    const near_r = @abs(x - r.right) <= hit;
    const near_t = @abs(y - r.top) <= hit;
    const near_b = @abs(y - r.bottom) <= hit;
    const near_mx = @abs(x - mx) <= hit;
    const near_my = @abs(y - my) <= hit;

    if (near_l and near_t) return .top_left;
    if (near_r and near_t) return .top_right;
    if (near_l and near_b) return .bottom_left;
    if (near_r and near_b) return .bottom_right;
    if (corners_only) return .none;
    if (near_mx and near_t) return .top;
    if (near_mx and near_b) return .bottom;
    if (near_l and near_my) return .left;
    if (near_r and near_my) return .right;
    return .none;
}
