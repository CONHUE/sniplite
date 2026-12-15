const Rect = @import("../platform/platform.zig").Rect;
pub fn box(x: i32, y: i32, w: i32, h: i32) Rect {
    return .{ .left = x, .top = y, .right = x + w, .bottom = y + h };
}

// Callers check the popup bounds and scrollbar before looking up a row.
// Floor keeps the top padding of an inset list outside row zero.
pub const Rows = struct {
    bounds: Rect,
    height: i32,

    pub inline fn index(self: Rows, y: i32) i32 {
        return @divFloor(y - self.bounds.top, self.height);
    }

    pub inline fn item(self: Rows, i: i32) Rect {
        const top = self.bounds.top + i * self.height;
        return .{ .left = self.bounds.left, .top = top, .right = self.bounds.right, .bottom = top + self.height };
    }
};
