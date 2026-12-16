//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;

pub const fileClock = @import("core/clock.zig");
pub const fileEvent = @import("core/event.zig");



test {
    std.testing.refAllDecls(@This());
}
