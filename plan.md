# Plan de desarrollo — App de optimización de campañas Meta Ads

> **Regla de oro:** este documento es la única fuente de verdad. No se agrega nada
> que no esté aquí sin antes actualizar el plan. Cada paso se marca como hecho
> (`[x]`) solo cuando está terminado y verificado.

---

## 0. Visión del producto

Una **app de escritorio fácil de usar** que permite:

1. Conectar cualquier cuenta de Meta Ads (la propia del ecommerce y la de
   cualquier cliente).
2. Importar **fotos y videos locales** desde el disco y usarlos como creativos.
3. **Crear campañas completas en pocos clics** (campaña → conjunto de anuncios →
   anuncio) con buenas prácticas pre-cargadas.
4. **Monitorear y optimizar** campañas existentes con recomendaciones asistidas
   por IA (pausar lo que no rinde, reasignar presupuesto, sugerir creativos).

**Público objetivo:** dueños de ecommerce y media buyers que quieren lanzar y
optimizar rápido sin pelear con el Ads Manager.

### Stack técnico (decidido)

| Capa | Tecnología | Por qué |
|------|-----------|---------|
| Shell de escritorio | **zero-native.dev** (WebView + Zig) | Binarios chicos, multiplataforma (macOS/Linux), acceso nativo a disco y keychain |
| UI | **React + Vite** (frontend `react` del scaffold de zero-native) | SPA limpia para WebView local, sin overhead de SSR; dev server rápido |
| Capa nativa | **Zig** | Acceso a filesystem local, almacenamiento seguro de tokens, llamadas HTTP a Meta sin exponer secretos al WebView |
| API publicitaria | **Meta Marketing API** (Graph API v latest) | Crear/leer campañas, subir creativos, insights |
| Cerebro de optimización | **Claude API** (`claude-opus-4-8` / `claude-sonnet-4-6`) | Generar recomendaciones y copys |

> **Decisión clave de seguridad:** los tokens de acceso de Meta y las llamadas a
> la Marketing API se manejan en la **capa Zig**, nunca en el WebView. El front
> solo habla con el backend nativo mediante el bridge de zero-native.

### Decisiones confirmadas (2026-06-24)

- [x] Plataforma objetivo inicial: **macOS** (Linux después).
- [x] Idioma de la UI: **español argentino (es-AR)** — voseo, inglés como segundo idioma más adelante.
- [x] Modelo de negocio: **app local single-user** para arrancar (multi-cuenta dentro del mismo usuario; SaaS queda fuera de alcance por ahora).

---

## Fase 1 — Scaffolding del proyecto

- [x] 1.1 Instalar prerequisitos: Zig 0.16.0 (brew), Node v24.15.0, npm 11.12.1, CLI `zero-native` 0.3.0 (npm global). ✅ 2026-06-24
- [x] 1.2 Generar el proyecto: `zero-native init metaads_optimizer --frontend react` (subcarpeta dentro del workspace). ✅ 2026-06-24
- [x] 1.3 Verificado el pipeline de build: `zig build` compila el binario nativo (`zig-out/bin/metaads-optimizer`) y `npm run build --prefix frontend` genera `frontend/dist`. Lanzar la ventana con `zig build run` queda para verificación visual del usuario. ✅ 2026-06-24
- [x] 1.4 Verificado el dev server de Vite (HTTP 200 en `127.0.0.1:5173`, sirve `lang="es-AR"`). Hot-reload con la ventana nativa (`zig build dev`) queda para verificación visual del usuario. ✅ 2026-06-24
- [x] 1.5 Estructura de carpetas creada (entrypoints Zig en `src/`; dominio en `src/native/`):
  - `src/native/` — módulos Zig de dominio (API client, storage, filesystem, bridge) — con README.
  - `frontend/` — UI React + Vite.
  - `shared/` — tipos/contratos compartidos del bridge — con README.
  - ✅ 2026-06-24
- [x] 1.6 Formateo/lint y hygiene: `zig fmt` (limpio), Prettier en frontend (`format`/`format:check`), path de zero-native portable (env → `npm root -g` → fallback), `package-lock.json` versionado, `.gitignore` con `zig-out/`/`.zig-cache/`. ✅ 2026-06-24

**Criterio de salida:** la app abre, muestra una pantalla "Hola" desde React y
hace un round-trip de prueba al backend Zig.

---

## Fase 2 — Acceso a la Meta Marketing API

- [x] 2.1 App creada en Meta for Developers (App ID `2177514352825311`). ✅ 2026-06-24
- [x] 2.2 Marketing API operativa con permisos suficientes (el token lee `/me/adaccounts` y devuelve 5 cuentas). ✅ 2026-06-24
- [ ] 2.3 Configurar la pantalla de OAuth y los redirect URIs (loopback local). **Pendiente** — se necesita para la Fase 3 (login OAuth).
- [~] 2.4 `META_APP_ID` cargado en `.env`. **Falta el `META_APP_SECRET`** (requerido para el intercambio de token long-lived en Fase 3.2).
- [x] 2.5 Documentado en `metaads_optimizer/docs/meta-setup.md` el paso a paso completo + `.env.example`. ✅ 2026-06-24
- [x] 2.6 Token probado con `scripts/test-token.sh` contra `GET /me/adaccounts` (Graph API `v23.0`): devuelve 5 cuentas publicitarias. ✅ 2026-06-24

> **Estado Fase 2:** funcional. Falta solo `META_APP_SECRET` y configurar el
> redirect URI de OAuth (2.3) para habilitar la Fase 3. Guía: `docs/meta-setup.md`.

**Criterio de salida:** podemos listar las ad accounts de un usuario de prueba
con un token obtenido a mano.

---

## Fase 3 — Autenticación y almacenamiento seguro

> **Decisión 2026-06-24 (MVP):** para no frenar el desarrollo, el MVP usa un
> **token de acceso manual** cargado en `.env` (`META_ACCESS_TOKEN`). El flujo
> OAuth completo (que requiere el `META_APP_SECRET`) se difiere hasta tener el
> secret. Esto desbloquea Fases 4+ ya mismo.

- [x] 3.0 (MVP) **Puente Zig↔React funcionando.** Comando `meta.listAdAccounts`: el handler nativo llama a la Graph API (vía curl sobre un `std.Io.Threaded` propio, para no reentrar el event loop del runtime) y devuelve las cuentas al frontend. Verificado con el servidor de automation: `bridge.dispatch ... response_bytes=1005` (las 5 cuentas), sin errores. UI con botón "Cargar cuentas publicitarias". ✅ 2026-06-24
- [ ] 3.1 (Diferido) Implementar el **flujo OAuth**: abrir navegador → callback loopback → intercambiar `code` por token. *Requiere App Secret + redirect URI.*
- [ ] 3.2 (Diferido) Intercambiar short-lived por **long-lived** (60 días) y manejar refresh/expiración. *Requiere App Secret.*
- [ ] 3.3 Guardar tokens en el **Keychain** del sistema vía Zig, nunca en texto plano. *(MVP arranca con `.env`; migrar a Keychain acá.)*
- [ ] 3.4 Exponer al front, vía bridge: `login()`, `logout()`, `getAuthStatus()`.
- [ ] 3.5 Soportar **múltiples cuentas/clientes** (lista de conexiones guardadas).
- [ ] 3.6 Pantalla de login + selector de cuenta conectada.

**Criterio de salida (MVP):** la app, con el token en `.env`, habla con Meta vía
el puente nativo. **Criterio final:** login OAuth desde la UI + token en Keychain.

> **Pendiente de seguridad (registrado):** el MVP pasa el token a `curl` por
> argumento (visible en `ps`). Mover a header vía stdin o a llamada HTTP nativa
> antes de release (ver Fase 12.4).

---

## Fase 4 — Selección de cuenta y modelo de datos

- [~] 4.1 Listar ad accounts (`GET /me/adaccounts`): **listado funcionando** vía `meta.listAdAccounts` (hecho en 3.0). Falta el selector de cuenta activa.
- [ ] 4.2 Listar Páginas e Instagram asociados (necesarios para crear anuncios).
- [ ] 4.3 Definir el modelo de datos local (caché): cuentas, páginas, pixels/datasets, campañas, ad sets, ads.
- [ ] 4.4 Detectar el **Pixel / Dataset** de la cuenta (clave para optimizar conversiones de ecommerce).
- [ ] 4.5 Pantalla "Dashboard de cuenta" con estado general.

**Criterio de salida:** elegida una cuenta, se ve su página, pixel y campañas
existentes.

---

## Fase 5 — Importación de medios locales (fotos y videos)

- [ ] 5.1 Selector de archivos nativo (Zig) para elegir fotos/videos del disco.
- [ ] 5.2 Soporte drag & drop de archivos en la UI.
- [ ] 5.3 Validar formato/tamaño/relación de aspecto según specs de Meta (feed 1:1/4:5, stories/reels 9:16).
- [ ] 5.4 Generar **previews/thumbnails** localmente.
- [ ] 5.5 (Opcional v2) Recorte/redimensionado automático a los placements más comunes.
- [ ] 5.6 Biblioteca local de medios reutilizables.

**Criterio de salida:** el usuario arrastra fotos/videos, los ve previsualizados
y validados contra las specs.

---

## Fase 6 — Subida de creativos a Meta

- [ ] 6.1 Subir imágenes: `POST act_<id>/adimages` → obtener `image_hash`.
- [ ] 6.2 Subir videos: `POST act_<id>/advideos` → manejar procesamiento async y estado.
- [ ] 6.3 Crear **ad creative** (`POST act_<id>/adcreatives`) con `object_story_spec` (page, mensaje, link, CTA).
- [ ] 6.4 Generar **previews del anuncio** (`GET /<creative>/previews`) antes de publicar.
- [ ] 6.5 Manejo de errores y reintentos en subidas grandes.

**Criterio de salida:** una foto/video local termina convertida en un ad
creative válido y previsualizable en la app.

---

## Fase 7 — Creación de campañas (flujo en pocos clics)

- [ ] 7.1 Wizard de 3 pasos: **Campaña → Conjunto → Anuncio**.
- [ ] 7.2 Campaña: `POST act_<id>/campaigns` con objetivo (ej. `OUTCOME_SALES`), `special_ad_categories`, presupuesto (CBO opcional).
- [ ] 7.3 Ad set: `POST act_<id>/adsets` con presupuesto, puja, **targeting**, optimización (`OFFSITE_CONVERSIONS`), pixel + evento (Purchase), placements.
- [ ] 7.4 Ad: `POST act_<id>/ads` enlazando el creative de la Fase 6.
- [ ] 7.5 **Plantillas/presets** de configuración (ej. "Ecommerce conversiones", "Tráfico", "Reconocimiento") para acelerar.
- [ ] 7.6 Crear todo en estado **PAUSED** por defecto y publicar con confirmación explícita.
- [ ] 7.7 Validaciones previas (budget mínimo, targeting válido) antes de enviar.

**Criterio de salida:** desde fotos/videos locales se crea una campaña completa,
en pausa, lista para activar con un click.

---

## Fase 8 — Insights y dashboard de rendimiento

- [ ] 8.1 Traer insights (`GET /<entity>/insights`): spend, impresiones, CTR, CPC, CPM, ROAS, conversiones, CPA.
- [ ] 8.2 Vistas por campaña / ad set / ad, con rango de fechas.
- [ ] 8.3 Gráficos de tendencia y comparativas.
- [ ] 8.4 Alertas de anomalías (caída de ROAS, subida de CPA, fatiga de creativo).
- [ ] 8.5 Exportar reporte (CSV/PDF) por cliente.

**Criterio de salida:** el usuario ve el rendimiento real de sus campañas con
métricas de ecommerce.

---

## Fase 9 — Motor de optimización (IA)

- [ ] 9.1 Definir reglas base: pausar ads con CPA > umbral, escalar ganadores, detectar fatiga (frecuencia alta + CTR cayendo).
- [ ] 9.2 Integrar **Claude API** para recomendaciones en lenguaje natural a partir de los insights.
- [ ] 9.3 Generación de **copys y variantes de creativo** sugeridas.
- [ ] 9.4 Panel "Recomendaciones" con acciones de 1 click (cada acción muestra el cambio antes de aplicar).
- [ ] 9.5 Aplicar cambios vía API (`POST /<entity>` para update de budget, estado, puja).
- [ ] 9.6 Registro de cambios aplicados (historial/auditoría).
- [ ] 9.7 (v2) Reglas automáticas programadas (corren en background).

**Criterio de salida:** la app sugiere optimizaciones accionables y puede
aplicarlas con aprobación del usuario.

---

## Fase 10 — Multi-cliente ("para cualquiera")

- [ ] 10.1 Gestión de múltiples cuentas/clientes con cambio rápido.
- [ ] 10.2 Aislamiento de datos y tokens por cliente.
- [ ] 10.3 Branding/preset por cliente (página, pixel, plantillas).
- [ ] 10.4 Vista consolidada multi-cuenta (opcional).

**Criterio de salida:** se administra el ecommerce propio y cuentas de terceros
sin mezclar datos.

---

## Fase 11 — Empaquetado y distribución

- [ ] 11.1 Build de release con `zig build` (binario optimizado).
- [ ] 11.2 Empaquetar `.app` para macOS; firmar y notarizar. **Pendiente registrado (review 2026-06-24):** definir un `bundle_id` propio (ej. `com.<dominio>.metaads`) en `app.zon` + `src/main.zig` y centralizarlo, antes de atar Keychain/estado de ventana al id genérico `dev.zero_native.*`.
- [ ] 11.3 (Después) build para Linux.
- [ ] 11.4 Autoupdate / versionado.
- [ ] 11.5 Onboarding de primera vez dentro de la app.

**Criterio de salida:** un instalable que cualquiera puede abrir y usar.

---

## Fase 12 — QA y cumplimiento

- [ ] 12.1 Tests del bridge Zig↔React y del API client.
- [ ] 12.2 Pruebas con cuenta sandbox de Meta antes de tocar dinero real.
- [ ] 12.3 Revisar **políticas de publicidad de Meta** y manejo de `special_ad_categories`.
- [ ] 12.4 Revisión de seguridad (tokens, secretos, permisos mínimos). **Pendientes registrados (review 2026-06-24):**
  - No permitir el origin de dev `http://127.0.0.1:5173` en builds de release (gatear por modo dev/release vía `build_options` en `src/main.zig`).
  - Unificar la `SecurityPolicy` (incl. `external_links = deny`) leyéndola del manifest `app.zon`, en vez de duplicar valores hardcodeados en `src/main.zig`.
- [ ] 12.5 Solicitar **App Review** de Meta para los permisos en producción.

**Criterio de salida:** app estable, segura y conforme a las políticas de Meta.

---

## Roadmap resumido (orden de ataque)

1. **MVP usable:** Fases 1 → 7 (login + importar medios + crear una campaña).
2. **Optimización:** Fases 8 → 9 (ver rendimiento + recomendaciones).
3. **Producto:** Fases 10 → 12 (multi-cliente + empaquetado + compliance).

---

## Bitácora de decisiones

> Registrar aquí cada desvío o decisión nueva. Si cambia el alcance, primero se
> edita el plan, después se programa.

- 2026-06-24 — Plan inicial creado.
- 2026-06-24 — Confirmado: macOS primero, UI en español argentino (es-AR, voseo), app local single-user para arrancar.
- 2026-06-24 — Frontend cambiado de `next` a `react` (React + Vite): SPA más simple para un WebView local, sin SSR ni export estático. Proyecto en subcarpeta `metaads_optimizer/`.
- 2026-06-24 — **Primer comando real del bridge (Fase 3.0 MVP):** `meta.listAdAccounts` end-to-end (React → Zig → Graph API → cuentas). Aprendizaje: ejecutar subprocesos con el `io` del runtime deadlockea por reentrancia; se resuelve con un `std.Io.Threaded` propio. Verificado en su momento vía automation (`response_bytes=1005`, 5 cuentas).
- 2026-06-26 — Removido `zero://inline` de los origins del bridge en el código commiteado (policy más cerrada para producción). Era solo para smoke tests de automation: re-agregarlo temporalmente si se quiere correr `zero-native automate bridge`. La verificación visual del round-trip se hace con `zig build run` (el binario pelado no sirve el `dist` y el event loop idle no consume comandos de automation).
- 2026-06-24 — **Fase 2 en curso:** creados `docs/meta-setup.md`, `.env.example` y `scripts/test-token.sh`. Pasos 2.1–2.4 y 2.6 dependen de acción manual del usuario en Meta for Developers.
- 2026-06-24 — **Fase 1 completada.** Revisión por dos agentes (adherencia al plan + code review). Fixes aplicados: path de zero-native portable, `package-lock.json` versionado, estructura `src/native/` + `shared/`, UI en es-AR, ventana 1100×720, test real, `zig fmt` + Prettier. Ítems de seguridad/firma diferidos y registrados en Fases 11.2 y 12.4 (no se adelantan fases).
