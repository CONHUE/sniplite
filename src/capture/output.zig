const types = @import("../platform/platform.zig");
const commands = @import("../core/action.zig");
const Rect = types.Rect;

// A consumer borrows the pixels until return. A rejected copy keeps the selection.
// Only copy supplies pixels. Other actions report how the user finished.
pub const CaptureSink = *const fn (ctx: ?*anyopaque, display: i32, box: Rect, bgra: ?[*]const u32, png: ?[*]const u8, len: usize, action: commands.CaptureAction, scrolling: bool) callconv(.c) bool;

pub const CaptureReply = struct {
    sink: CaptureSink,
    ctx: ?*anyopaque,
    display: i32,
    region: Rect,

    pub fn copy(self: CaptureReply, pixels: []const u32, width: i32, height: i32) bool {
        var box = self.region;
        box.right = box.left + width;
        box.bottom = box.top + height;
        return self.sink(self.ctx, self.display, box, pixels.ptr, null, 0, .copy, true);
    }
};
