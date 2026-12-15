// Layout uses physical pixels. Insets affect paint only, never the hit target.
pub noinline fn px(value: f32, scale: f32) i32 {
    return @intFromFloat(@round(value * scale));
}

pub fn float(n: i32) f32 {
    return @floatFromInt(n);
}
