//! Cliente de la Meta Marketing API (capa nativa Zig).
//!
//! MVP: usa `curl` con el token de acceso de `.env` (META_ACCESS_TOKEN). El
//! token vive en la capa nativa, no en el WebView. La migracion a HTTP nativo
//! (std.http) + Keychain esta registrada en el plan (Fases 3.3 y 12.4).
//!
//! Importante: el subproceso corre sobre un `std.Io.Threaded` propio, NO sobre
//! el `io` cooperativo del runtime. Usar el io del runtime reentra y deadlockea
//! el event loop mientras espera al hijo.
const std = @import("std");

const default_graph_version = "v23.0";
const graph_host = "https://graph.facebook.com";
const curl_path = "/usr/bin/curl";
const max_seconds = "20";

/// Lista las cuentas publicitarias del usuario (GET /me/adaccounts).
/// Devuelve el JSON crudo de la Graph API dentro de `output`.
pub fn listAdAccounts(env_map: *std.process.Environ.Map, output: []u8) anyerror![]const u8 {
    const fields = "account_id,name,account_status,currency,timezone_name";
    return graphGet(env_map, "me/adaccounts", fields, output);
}

/// GET generico contra la Graph API: arma la URL con la version configurada,
/// agrega `fields` y el `access_token`, ejecuta curl y copia la respuesta.
fn graphGet(
    env_map: *std.process.Environ.Map,
    edge: []const u8,
    fields: []const u8,
    output: []u8,
) anyerror![]const u8 {
    const token = env_map.get("META_ACCESS_TOKEN") orelse {
        return std.fmt.bufPrint(output, "{{\"error\":{{\"message\":\"Falta META_ACCESS_TOKEN en .env\"}}}}", .{});
    };
    const version = env_map.get("META_GRAPH_VERSION") orelse default_graph_version;

    const allocator = std.heap.page_allocator;

    const url = try std.fmt.allocPrint(allocator, "{s}/{s}/{s}", .{ graph_host, version, edge });
    defer allocator.free(url);

    const fields_arg = try std.fmt.allocPrint(allocator, "fields={s}", .{fields});
    defer allocator.free(fields_arg);

    const token_arg = try std.fmt.allocPrint(allocator, "access_token={s}", .{token});
    defer allocator.free(token_arg);

    // io bloqueante propio, separado del runtime, para no reentrar su event loop.
    var threaded: std.Io.Threaded = .init(allocator, .{});
    defer threaded.deinit();
    const io = threaded.io();

    const result = std.process.run(allocator, io, .{
        .argv = &.{
            curl_path,          "-sS",       "-G",
            "--max-time",       max_seconds, url,
            "--data-urlencode", fields_arg,  "--data-urlencode",
            token_arg,
        },
        .stdout_limit = .limited(900 * 1024),
        .stderr_limit = .limited(8 * 1024),
    }) catch |err| {
        return std.fmt.bufPrint(output, "{{\"error\":{{\"message\":\"curl fallo: {s}\"}}}}", .{@errorName(err)});
    };
    defer allocator.free(result.stdout);
    defer allocator.free(result.stderr);

    if (result.stdout.len == 0) {
        return std.fmt.bufPrint(output, "{{\"error\":{{\"message\":\"Sin respuesta de la Graph API\"}}}}", .{});
    }
    if (result.stdout.len > output.len) return error.ResponseTooLarge;

    @memcpy(output[0..result.stdout.len], result.stdout);
    return output[0..result.stdout.len];
}
