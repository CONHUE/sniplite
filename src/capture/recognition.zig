// An attached panel follows the latest revision. Detached requests retain
// their own destination even if another capture replaces the selection.
const types = @import("../platform/platform.zig");
const commands = @import("../core/action.zig");
const CaptureReply = @import("output.zig").CaptureReply;

pub const Recognition = struct {
    job: ?struct {
        platform: *const types.Platform,
        reply: ?CaptureReply,
        scrolling: bool,
        copy: bool,
    } = null,

    pub fn submit(self: *Recognition, platform: *const types.Platform, dest: ?CaptureReply, px: [*]const u32, width: i32, height: i32, copy: bool, scrolling: bool) bool {
        const run = platform.ocr_recognize_async orelse return false;
        if (self.job != null) return false;
        var reply = dest;
        if (reply) |*r| {
            r.region.right = r.region.left + width;
            r.region.bottom = r.region.top + height;
        }
        self.job = .{ .platform = platform, .reply = reply, .scrolling = scrolling, .copy = copy };
        if (run(platform.context, px, width, height, width, recognition_done, self)) return true;
        self.job = null;
        return false;
    }

    fn recognition_done(text: [*]const u8, len: usize, ok: bool, ctx: ?*anyopaque) callconv(.c) void {
        const self: *Recognition = @ptrCast(@alignCast(ctx orelse return));
        const job = self.job orelse return;
        self.job = null;
        const p = job.platform;
        var action: commands.CaptureAction = .failure;
        if (ok and len > 0) {
            if (!job.copy and p.ocr_show_result != null) {
                p.ocr_show_result.?(p.context, text, len);
                action = .view;
            } else if (p.clipboard_write_text) |write| {
                if (write(p.context, text, len)) action = .text;
            }
        }
        if (job.reply) |r| _ = r.sink(r.ctx, r.display, r.region, null, null, 0, action, job.scrolling);
    }
};

pub const Panel = struct {
    open: bool = false,
    busy: bool = false,
    copy_pending: bool = false,
    session: u64 = 0,
    revision: u64 = 0,

    pub fn dismiss(self: *Panel, platform: *const types.Platform, notify: bool) void {
        if (!self.open) return;
        // An outstanding read still owns its callback after the panel closes.
        self.open = false;
        self.copy_pending = false;
        self.revision = 0;
        if (notify) {
            if (platform.ocr_panel) |panel| panel(platform.context, -1, .{}, null, 0);
        }
    }

    pub fn current(self: Panel, session: u64, revision: u64) bool {
        return self.session == session and self.revision == revision;
    }

    pub fn completed(self: *Panel, stable: bool, session: u64, revision: u64) enum { ignore, refresh, copy, show } {
        self.busy = false;
        if (!self.open) return .ignore;
        if (!stable) {
            self.revision = 0;
            return .ignore;
        }
        if (!self.current(session, revision)) return .refresh;
        if (!self.copy_pending) return .show;
        self.copy_pending = false;
        return .copy;
    }
};
