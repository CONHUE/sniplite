// The high byte of a DIB can change independently of RGB. Both hosts
// compare visible pixels and keep the encoder's native row pitch.
const std = @import("std");
const Rect = @import("../platform/platform.zig").Rect;

inline fn same(a: [*]const u32, b: [*]const u32, count: usize) bool {
    var i: usize = 0;
    const Vec = @Vector(4, u32);
    const rgb: Vec = @splat(0xffffff);
    while (i + 16 <= count) : (i += 16) {
        var diff: Vec = @splat(0);
        inline for (0..4) |lane| {
            const x: Vec = a[i + lane * 4 ..][0..4].*;
            const y: Vec = b[i + lane * 4 ..][0..4].*;
            diff |= x ^ y;
        }
        if (@reduce(.Or, (diff & rgb) != @as(Vec, @splat(0)))) return false;
    }
    while (i < count) : (i += 1) {
        if ((a[i] ^ b[i]) & 0xffffff != 0) return false;
    }
    return true;
}

pub fn bounds(a: [*]const u32, stride_a: usize, b: [*]const u32, stride_b: usize, width: usize, height: usize) ?Rect {
    var left = width;
    var right: usize = 0;
    var top = height;
    var bottom: usize = 0;
    for (0..height) |y| {
        const pa = a + y * stride_a;
        const pb = b + y * stride_b;
        if (same(pa, pb, width)) continue;
        top = @min(top, y);
        bottom = y + 1;
        for (0..left) |x| {
            if ((pa[x] ^ pb[x]) & 0xffffff != 0) {
                left = x;
                break;
            }
        }
        var end = width;
        while (end > right) : (end -= 1) {
            if ((pa[end - 1] ^ pb[end - 1]) & 0xffffff != 0) {
                right = end;
                break;
            }
        }
    }
    if (bottom == 0) return null;
    return .{ .left = @intCast(left), .top = @intCast(top), .right = @intCast(right), .bottom = @intCast(bottom) };
}

pub export fn snip_record_diff(a: [*]const u32, b: [*]const u32, width: u32, height: u32, out: *Rect) callconv(.c) bool {
    out.* = bounds(a, width, b, width, width, height) orelse return false;
    return true;
}
