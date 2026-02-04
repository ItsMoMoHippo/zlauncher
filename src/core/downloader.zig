const std = @import("std");
const deque = @import("../util/types.zig").Deque;

pub const DownloadTask = struct {
    url: []const u8,
    size: u64,
    sha1: []const u8,
    destination_path: []const u8,

    pub fn deinit(self: *DownloadTask, allocator: std.mem.Allocator) void {
        allocator.free(self.destination_path);
    }

    pub fn downloadToDest(self: *const DownloadTask, http_client: *std.http.Client) !void {
        const uri = try std.Uri.parse(self.url);

        var destination = try std.fs.createFileAbsolute(self.destination_path, .{});
        defer destination.close();

        var file_io_buf: [4096]u8 = undefined;
        var io_writer = destination.writer(&file_io_buf);
        const writer = &io_writer.interface;

        const request = try http_client.fetch(.{
            .method = .GET,
            .location = .{ .uri = uri },
            .response_writer = writer,
        });
        if (request.status != .ok) {
            std.log.debug("HTTP error: {s}", .{@tagName(request.status)});
            return error.HttpError;
        }

        try writer.flush();
    }
};
