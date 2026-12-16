const std = @import("std");

pub const Event = struct {
    timestamp: u64,
    seq: u64 = undefined,
    context: ?*anyopaque,
    action: *const fn (?*anyopaque) void,

    const Self = @This();

    pub fn run(self: *const Self) void {
        self.action(self.context);
    }
};

test "testing_event" {
    const Ctx = struct {
        ok: bool = false,
        num: u8,
        num2: u8,
    };
    var ctx1: Ctx = .{ .num = 2, .num2 = 2 };

    const action1 = struct {
        fn action1(ctx: ?*anyopaque) void {
            const c: *Ctx = @ptrCast(@alignCast(ctx.?));
            c.ok = true;
        }
    };

    const event1: Event = .{
        .timestamp = 360,
        .seq = 0,
        .context = &ctx1,
        .action = action1.action1,
    };
    event1.run();
    try std.testing.expect(ctx1.ok);

    var ctx2: Ctx = .{ .num = 1, .num2 = 2 };
    const action2 = struct {
        fn action2(ctx: ?*anyopaque) void {
            const c: *Ctx = @ptrCast(@alignCast(ctx.?));
            c.ok = true;
        }
    };

    const event2: Event = .{
        .timestamp = 360,
        .seq = 0,
        .context = &ctx2,
        .action = action2.action2,
    };

    event2.run();
    try std.testing.expect(ctx2.ok);
}
