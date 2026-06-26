const std = @import("std");
const runner = @import("runner");
const zero_native = @import("zero-native");
const meta_api = @import("native/meta_api.zig");

pub const panic = std.debug.FullPanic(zero_native.debug.capturePanic);

// Origenes permitidos para invocar comandos del bridge.
const bridge_origins = [_][]const u8{ "zero://app", "http://127.0.0.1:5173" };

// Politica de comandos del bridge (default-deny: solo lo listado se permite).
const command_policies = [_]zero_native.BridgeCommandPolicy{
    .{ .name = "meta.listAdAccounts", .origins = &bridge_origins },
};

const App = struct {
    env_map: *std.process.Environ.Map,
    handlers: [1]zero_native.BridgeHandler = undefined,

    fn app(self: *@This()) zero_native.App {
        return .{
            .context = self,
            .name = "metaads-optimizer",
            .source = zero_native.frontend.productionSource(.{ .dist = "frontend/dist" }),
            .source_fn = source,
        };
    }

    fn source(context: *anyopaque) anyerror!zero_native.WebViewSource {
        const self: *@This() = @ptrCast(@alignCast(context));
        return zero_native.frontend.sourceFromEnv(self.env_map, .{
            .dist = "frontend/dist",
            .entry = "index.html",
        });
    }

    fn bridge(self: *@This()) zero_native.BridgeDispatcher {
        self.handlers = .{
            .{ .name = "meta.listAdAccounts", .context = self, .invoke_fn = handleListAdAccounts },
        };
        return .{
            .policy = .{ .enabled = true, .commands = &command_policies },
            .registry = .{ .handlers = &self.handlers },
        };
    }
};

fn handleListAdAccounts(context: *anyopaque, invocation: zero_native.bridge.Invocation, output: []u8) anyerror![]const u8 {
    _ = invocation;
    const self: *App = @ptrCast(@alignCast(context));
    return meta_api.listAdAccounts(self.env_map, output);
}

const dev_origins = [_][]const u8{ "zero://app", "zero://inline", "http://127.0.0.1:5173" };

pub fn main(init: std.process.Init) !void {
    var app = App{ .env_map = init.environ_map };
    const dispatcher = app.bridge();
    try runner.runWithOptions(app.app(), .{
        .app_name = "Metaads Optimizer",
        .window_title = "Metaads Optimizer",
        .bundle_id = "dev.zero_native.metaads-optimizer",
        .icon_path = "assets/icon.icns",
        .bridge = dispatcher,
        .security = .{
            .navigation = .{ .allowed_origins = &dev_origins },
        },
    }, init);
}

test "app name is a valid lowercase slug" {
    const name = "metaads-optimizer";
    try std.testing.expect(name.len > 0);
    for (name) |c| {
        try std.testing.expect(std.ascii.isLower(c) or c == '-');
    }
}
