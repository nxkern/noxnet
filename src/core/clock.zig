const std = @import("std");

const errors = error{TimeMovedBackward};

pub const Clock = struct {
    current_time: u64 = 0,

    const Self = @This();

    pub fn now(self: *const Self) u64 {
        return self.current_time;
    }

    pub fn advanceTo(self: *Self, timestamp: u64) errors!void {
        try validate(self, timestamp);
        self.current_time = timestamp;
    }
    pub fn validate(self: *const Self, timestamp: u64) errors!void {
        if (timestamp < self.current_time) return errors.TimeMovedBackward;
        return;
    }
};

test "testing_clock" {
    var clock: Clock = .{};
    try clock.advanceTo(100);
    try std.testing.expect(clock.current_time == 100);
    try clock.advanceTo(100);
    try std.testing.expect(clock.current_time == 100);
    try clock.advanceTo(300);
    try std.testing.expect(clock.current_time == 300);
    try std.testing.expectError(errors.TimeMovedBackward, clock.advanceTo(200));
    try std.testing.expect(clock.current_time == 300);
}
