const std = @import("std");

pub const CONFIG = struct {
    TIMELINE: u32,

    const Self = @This();

    pub fn configInit() Self {
        return Self{
            .TIMELINE = 3600,
        };
    }
};
