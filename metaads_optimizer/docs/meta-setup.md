# Configurar el acceso a la Meta Marketing API

Guía paso a paso (Fase 2 del `plan.md`) para que cualquiera —vos o un cliente—
registre su propia app de Meta y obtenga acceso a la Marketing API.

> Toda la config sensible (App ID, App Secret) va en un archivo `.env` local que
> **NO se versiona** (ya está en `.gitignore`). Ver `.env.example`.

---

## 1. Crear la app en Meta for Developers

1. Entrá a **https://developers.facebook.com/** e iniciá sesión con tu cuenta de
   Facebook.
2. **Mis apps → Crear app** (directo: https://developers.facebook.com/apps/creation/).
3. Tipo de app: **Empresa / Business**.
4. Nombre: ej. `Metaads Optimizer`. Asociala a tu **Business Manager**
   (si no tenés, creá uno en https://business.facebook.com/).

## 2. Agregar la Marketing API

1. En el panel de la app: **Agregar producto** → **Marketing API** → *Configurar*.
2. (Recomendado) En **Marketing API → Herramientas** podés generar un
   **token de acceso de prueba** con permisos, útil para el paso 6.

## 3. Copiar credenciales

1. **Configuración → Básica**.
2. Copiá el **App ID** (`META_APP_ID`).
3. Mostrá y copiá el **App Secret** (`META_APP_SECRET`).
4. Pegalos en tu `.env` local (ver paso 5). **No los pegues en chats ni los
   subas al repo.**

## 4. Permisos requeridos

La app va a pedir estos permisos vía OAuth (App Review necesario para producción
— Fase 12.5; en modo desarrollo funcionan con usuarios de prueba/admins de la app):

| Permiso | Para qué |
|---|---|
| `ads_management` | Crear/editar campañas, ad sets, ads, creativos |
| `ads_read` | Leer insights y entidades |
| `business_management` | Acceder a Business Manager y cuentas |
| `pages_show_list` | Listar Páginas para los anuncios |
| `pages_read_engagement` | Leer datos de la Página asociada al anuncio |

## 5. Configurar el `.env` local

Copiá la plantilla y completá:

```sh
cp .env.example .env
```

```
META_APP_ID=tu_app_id
META_APP_SECRET=tu_app_secret
META_GRAPH_VERSION=v23.0          # usar la última estable disponible
META_REDIRECT_URI=http://localhost:8765/callback
```

> **Versión de la Graph API:** usá la última estable que muestre el panel de tu
> app (Configuración → Avanzada, o la doc oficial). El valor de arriba es solo un
> ejemplo: confirmá cuál es la vigente.

## 6. Redirect URI (login desde la app de escritorio)

La app de escritorio usa OAuth con **loopback local**. En el panel:

1. **Casos de uso / Facebook Login → Configuración** (o **Productos → Facebook
   Login**), agregá en **URIs de redireccionamiento de OAuth válidos**:
   ```
   http://localhost:8765/callback
   ```
2. Esto se implementa en la Fase 3 (flujo OAuth nativo en Zig).

## 7. Probar un token a mano (cierre de Fase 2)

Generá un token de prueba (paso 2) y verificá que lista tus cuentas
publicitarias con el script incluido:

```sh
META_ACCESS_TOKEN="EAAB..." ./scripts/test-token.sh
```

Si ves un JSON con tus `act_<id>` y nombres de cuenta, la Fase 2 está OK.

---

## Qué necesito de vos para seguir

- `META_APP_ID` y `META_APP_SECRET` cargados en tu `.env` (no me los pegues en
  el chat; alcanza con que estén en el archivo local).
- Confirmar la **versión vigente de la Graph API** (`META_GRAPH_VERSION`).
- Un **token de acceso de prueba** para correr `scripts/test-token.sh`.
