const std = @import("std");

const taskQueue = @import("eventQueue.zig");
const event = @import("event.zig");

pub const Simulation = struct {
    queue: taskQueue.EventQueue = .{},

    const Self = @This();

    pub fn schelude(self: *Self, timestamp: u64, ctx: ?*anyopaque, action: *const fn (?*anyopaque) void) !void {
        try self.queue.push(timestamp, ctx, action);
    }

    pub fn step(self: *Self) !bool {
        const isEvent = try self.queue.pop();
        if (isEvent) |ev| {
            ev.run();
            return true;
        } else {
            return false;
        }
    }

    pub fn run(self: *Self) !void {
        while (try self.step()) {}
    }
};

test "testing_simulation" {
    var simulation: Simulation = .{};

    const ctx = struct {
        ok: bool = false,
        simulations: *Simulation,
        counter: usize = 0,
        arr: [3]u64 = undefined,
    };

    var ctx1: ctx = .{ .simulations = &simulation };

    const action = struct {
        fn action1(ctxs: ?*anyopaque) void {
            const c: *ctx = @ptrCast(@alignCast(ctxs.?));
            c.arr[c.counter] = c.simulations.queue.clock.now();
            c.counter += 1;
        }
    };

    var prng = std.Random.DefaultPrng.init(std.testing.random_seed);
    const rand = prng.random();
    var values = [_]u64{ 1, 2, 3 };
    rand.shuffle(u64, &values);

    for (values) |i| {
        try simulation.schelude(i * 10, &ctx1, action.action1);
    }

    try simulation.run();

    try std.testing.expectEqual(3, ctx1.counter);
    const expected = [3]u64{ 10, 20, 30 };
    try std.testing.expectEqual(expected, ctx1.arr);
    try std.testing.expectEqual(30, simulation.queue.clock.now());
    try std.testing.expectEqual(0, simulation.queue.len);
}
