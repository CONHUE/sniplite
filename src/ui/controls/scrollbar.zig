// Geometry is shared by pixel-scrolled pages and row-scrolled menus.
// Pointer offsets are measured from the top of the thumb, not its center.
const std = @import("std");
const Rect = @import("../../platform/platform.zig").Rect;

pub const Scrollbar = struct {
    track: Rect,
    visible: i32,
    total: i32,
    minimum: i32,

    fn length(self: Scrollbar) i32 {
        const h = self.track.height();
        return @min(h, @max(self.minimum, @divTrunc(h * self.visible, self.total)));
    }

    pub fn thumb(self: Scrollbar, offset: i32) Rect {
        if (self.total <= self.visible or self.track.is_empty()) return .{};
        const size = self.length();
        const top = self.track.top + @divTrunc((self.track.height() - size) * offset, self.total - self.visible);
        return .{ .left = self.track.left, .right = self.track.right, .top = top, .bottom = top + size };
    }

    pub fn drag(self: Scrollbar, y: i32, grab: i32, current: i32, comptime rows: bool) i32 {
        if (self.total <= self.visible or self.track.is_empty()) return current;
        const travel = self.track.height() - self.length();
        if (travel <= 0) return current;
        const pos = std.math.clamp(y - self.track.top - grab, 0, travel);
        const bias = if (rows) @divTrunc(travel, 2) else 0;
        return @divTrunc(pos * (self.total - self.visible) + bias, travel);
    }
};
