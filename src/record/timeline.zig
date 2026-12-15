// Monotonic milliseconds, on the UI thread only. Media timestamps stay
// in the encoder's time base and never pass through the toolbar clock.
pub const Timeline = extern struct {
    origin: u64,
    paused_at: u64,
    deadline: u64,
    remaining: i32,
    next_ms: u32,

    pub fn begin(self: *Timeline, now: u64, seconds: i32) void {
        self.deadline = now + @as(u64, @intCast(seconds)) * 1000;
        self.remaining = seconds;
        self.next_ms = 1000;
    }

    pub fn countdown(self: *Timeline, now: u64) bool {
        const left = self.deadline -| now;
        const value: i32 = @intCast((left + 999) / 1000);
        self.next_ms = if (left == 0) 0 else @intCast((left - 1) % 1000 + 1);
        defer self.remaining = value;
        return self.remaining != value;
    }

    pub fn resume_clock(self: *Timeline, now: u64) void {
        self.origin += now -| self.paused_at;
    }
};
