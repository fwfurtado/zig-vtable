//! By convention, root.zig is the root source file when making a library. If
//! you are making an executable, the convention is to delete this file and
//! start with main.zig instead.
const std = @import("std");
const testing = std.testing;

pub export fn add(a: i32, b: i32) i32 {
    return a + b;
}

pub const Endpoint = struct {
    ptr: *anyopaque,
    getFn: *const fn (ptr: *anyopaque, data: []const u8) anyerror!void,
    postFn: *const fn (ptr: *anyopaque, data: []const u8) anyerror!void,

    pub fn init(ptr: anytype) Endpoint {
        const T = @TypeOf(ptr);
        const ptr_info = @typeInfo(T);

        const gen = struct {
            pub fn get(pointer: *anyopaque, data: []const u8) anyerror!void {
                const self: T = @ptrCast(@alignCast(pointer));

                if (!std.meta.hasMethod(T, "get") ){
                    std.debug.print("Error: No get function found in struct\n", .{});
                    return;
                }

                return @call(.always_inline, ptr_info.pointer.child.get, .{ self, data });
            }

            pub fn post(pointer: *anyopaque, data: []const u8) anyerror!void {
                const self: T = @ptrCast(@alignCast(pointer));

                if (!std.meta.hasMethod(T, "post") ){
                    std.debug.print("Error: No post function found in struct\n", .{});
                    return;
                }

                return @call(.always_inline, ptr_info.pointer.child.post, .{ self, data });
            }
        };

        return .{
            .ptr = ptr,
            .getFn = gen.get,
            .postFn = gen.post,
        };
    }

    pub fn get(self: Endpoint, data: []const u8) !void {
        return self.getFn(self.ptr, data);
    }

    pub fn post(self: Endpoint, data: []const u8) !void {
        return self.postFn(self.ptr, data);
    }
};

const MyEndpoint = struct {
    pub fn get(_: *MyEndpoint, data: []const u8) anyerror!void {
        std.debug.print("GET called with data: {s}\n", .{data});
    }

    // pub fn post(_: *MyEndpoint, data: []const u8) anyerror!void {
    //    std.debug.print("POST called with data: {s}\n", .{data});
    // }

    fn endpoint(self: *MyEndpoint) Endpoint {
        return Endpoint.init(self);
    }
};
test "endpoint test" {
    var ep: MyEndpoint = MyEndpoint{};
    const endpoint = ep.endpoint();
    const data = "Hello, World!";

    try endpoint.get(data);
    try endpoint.post(data);
}
