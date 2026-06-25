# src/native

Módulos de dominio de la **capa nativa (Zig)**. Los entrypoints del shell
(`src/main.zig`, `src/runner.zig`) quedan en `src/`; acá viven los módulos que se
van a ir agregando según el plan:

- `meta_api.zig` — cliente de la Meta Marketing API (Fases 2, 4, 6, 7, 8, 9).
- `storage.zig` — almacenamiento seguro de tokens en el Keychain (Fase 3).
- `media.zig` — acceso a fotos/videos del filesystem local (Fase 5).
- `bridge.zig` — handlers del puente JS↔Zig (`window.zero.invoke`).

> Regla: los secretos y las llamadas a Meta viven acá, nunca en el WebView.
> Ver `plan.md` (sección de seguridad y Fase 1.5).
