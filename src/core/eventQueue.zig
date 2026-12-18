const std = @import("std");
const Task = @import("event.zig");
const clk = @import("clock.zig");

const errors = error{QueueFull};

pub const EventQueue = struct {
    buf: [10]Task.Event = undefined,
    len: usize = 0,
    next_seq: u64 = 0,
    clock: clk.Clock = .{},

    const Self = @This();

    pub fn push(self: *Self, timestamp: u64, ctx: ?*anyopaque, action: *const fn (?*anyopaque) void) !void {
        if (self.len >= 10) return errors.QueueFull;

        const item = Task.Event{ .timestamp = timestamp, .seq = self.next_seq, .context = ctx, .action = action };

        try self.clock.validate(timestamp);
        self.next_seq += 1;
        self.buf[self.len] = item;
        self.len += 1;

        std.mem.sort(Task.Event, self.buf[0..self.len], {}, sortedAsc);
    }

    pub fn pop(self: *Self) !?Task.Event {
        if (self.len == 0) return null;

        const first = self.buf[0];
        try self.clock.advanceTo(first.timestamp);
        var i: usize = 1;
        while (i < self.len) : (i += 1) {
            self.buf[i - 1] = self.buf[i];
        }
        self.len -= 1;
        return first;
    }

    fn sortedAsc(_: void, a: Task.Event, b: Task.Event) bool {
        if (a.timestamp == b.timestamp) return a.seq < b.seq;
        return a.timestamp < b.timestamp;
    }
};

test "pushed_list" {
    const Ctx = struct {
        ok: bool = false,
        num: u1,
        num2: u1,
    };
    var ctx1: Ctx = .{ .num2 = 0, .num = 1 };
    const action1 = struct {
        fn action1(ctx: ?*anyopaque) void {
            const c: *Ctx = @ptrCast(@alignCast(ctx.?));
            c.ok = !c.ok;
        }
    };
    const events = [_]Task.Event{ .{
        .timestamp = 200,
        .context = &ctx1,
        .action = action1.action1,
    }, .{
        .timestamp = 120,
        .context = &ctx1,
        .action = action1.action1,
    }, .{
        .timestamp = 120,
        .context = &ctx1,
        .action = action1.action1,
    } };

    var order: EventQueue = .{};

    for (events) |value| {
        try order.push(value.timestamp, value.context, value.action);
    }

    const expected = [_]Task.Event{
        .{ .timestamp = 120, .seq = 1, .context = &ctx1, .action = action1.action1 },
        .{ .timestamp = 120, .seq = 2, .context = &ctx1, .action = action1.action1 },
        .{ .timestamp = 200, .seq = 0, .context = &ctx1, .action = action1.action1 },
    };
    try std.testing.expectEqualSlices(Task.Event, expected[0..], order.buf[0..order.len]);
}

test "pop_items" {
    const Ctx = struct {
        ok: bool = false,
        num1: u1,
        num2: u1,
    };

    var ctx1: Ctx = .{ .num1 = 0, .num2 = 1 };

    const task = struct {
        fn action(ctx: ?*anyopaque) void {
            const c: *Ctx = @ptrCast(@alignCast(ctx.?));
            c.ok = !c.ok;
        }
    };

    const events = [_]Task.Event{ .{
        .timestamp = 200,
        .context = &ctx1,
        .action = task.action,
    }, .{
        .timestamp = 120,
        .context = &ctx1,
        .action = task.action,
    }, .{
        .timestamp = 120,
        .context = &ctx1,
        .action = task.action,
    } };

    var order: EventQueue = .{};

    for (events) |value| {
        try order.push(value.timestamp, value.context, value.action);
    }

    const expected = [_]Task.Event{
        .{ .timestamp = 120, .seq = 1, .context = &ctx1, .action = task.action },
        .{ .timestamp = 120, .seq = 2, .context = &ctx1, .action = task.action },
        .{ .timestamp = 200, .seq = 0, .context = &ctx1, .action = task.action },
    };

    for (expected) |want| {
        try std.testing.expectEqual(want, (try order.pop()).?);
    }
}

test "failed_push" {
    const Ctx = struct {
        queue: *EventQueue,
        create: bool = false,
        execute: bool = false,
        push_err: ?anyerror = null,
    };

    const task = struct {
        fn create(ctx: ?*anyopaque) void {
            const c: *Ctx = @ptrCast(@alignCast(ctx.?));
            c.create = true;
            c.queue.push(149, ctx, execute) catch |err| {
                c.push_err = err;
            };
        }

        fn execute(ctx: ?*anyopaque) void {
            const c: *Ctx = @ptrCast(@alignCast(ctx.?));
            c.execute = true;
        }
    };

    var order: EventQueue = .{};
    var ctx1: Ctx = .{ .queue = &order };
    try order.clock.advanceTo(150);

    try order.push(150, &ctx1, task.create);
    try order.push(151, &ctx1, task.execute);

    const len_before = order.len;
    const next_seq_before = order.next_seq;
    try std.testing.expectError(error.TimeMovedBackward, order.push(149, &ctx1, task.execute));
    try std.testing.expectEqual(len_before, order.len);
    try std.testing.expectEqual(next_seq_before, order.next_seq);

    order.buf[0].run();

    try std.testing.expect(ctx1.create);
    try std.testing.expect(!ctx1.execute);
    try std.testing.expectEqual(@as(?anyerror, error.TimeMovedBackward), ctx1.push_err);
    try std.testing.expectEqual(@as(usize, 2), order.len);

    for (order.buf[0..order.len]) |item| {
        try std.testing.expect(item.timestamp != 149);
    }
    try std.testing.expectEqual(next_seq_before, order.next_seq);
}
