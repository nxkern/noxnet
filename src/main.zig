const std = @import("std");
const builtin = @import("builtin");
const Io = std.Io;

pub const configs = .{ .config = @import("config/constants.zig") };

const noxnet = @import("noxnet");

pub fn main(init: std.process.Init) !void {
    var dbg_alloc = if (builtin.mode == .debug) std.heap.DebugAllocator(.{}){};
    const io = init.io;
    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;
    const config = @import("~").configs.config.CONFIG;

    defer {
        if (builtin.mode == .debug) {
            const check = dbg_alloc.deinit();
            if (check == .leak) std.debug.print("memory leak\n", .{});
        }
    }

    const cfg = config.configInit();

    std.debug.print("timeline: {d}\n", .{cfg.TIMELINE});

    try stdout_writer.flush();
}
