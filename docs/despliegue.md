# Despliegue

**Estado.** El proyecto todavía no existe en Cloudflare. Este documento recoge la configuración prevista y lo que no puede olvidarse porque no tiene otra comprobación que lo detecte. Cada apartado se pasa de «previsto» a «comprobado», con la fecha, cuando se haga en este proyecto.

## El proyecto en Cloudflare

Worker `mrb-web`, en la cuenta personal de Cloudflare, conectado con Workers Builds al repositorio `MabelRincon/mrb-web`, con `main` como rama de producción: cada push a `main` compila y despliega. Se sirve en `https://mabelrincon.pro`, con `www` redirigido a la raíz (apartado «Dominio propio y `www`»).

El resultado de cada despliegue aparece en GitHub como check «Workers Builds: mrb-web» del commit de `main`, con el `Version ID` desplegado, así que se puede consultar sin abrir el panel:

```bash
gh api repos/MabelRincon/mrb-web/commits/<sha>/check-runs
```

El nombre del Worker tiene que coincidir con `name` en `wrangler.json`. Si no coinciden, el build falla.

La app de GitHub «Cloudflare Workers and Pages» se instala con acceso solo a este repositorio, no a toda la cuenta.

Configuración en **Settings › Builds**:

| Campo             | Valor                |
| ----------------- | -------------------- |
| Production branch | `main`               |
| Build command     | `npm run build`      |
| Deploy command    | `npx wrangler deploy` |
| Root directory    | `/`                  |

En la versión estática inicial, antes de la migración a Astro, no hay comando de compilación: `wrangler.json` declara como carpeta de assets la carpeta donde están el HTML, el CSS y la imagen, y Workers Builds solo ejecuta el despliegue.

Los Preview builds están desactivados. Con ellos, cada push a otra rama, también las de Dependabot, se compilaría y se desplegaría como previsualización con código que todavía no ha pasado por un Pull Request.

### El token del despliegue

Workers Builds despliega con un token de usuario que se crea al conectar el repositorio, y queda en **My Profile › API Tokens**. Si el token se borra o se revoca, los despliegues fallan en la fase de despliegue. Se repone con **Create new token** en **Settings › Builds**.

El panel puede mostrar «Configured API token unavailable» aunque el token funcione. Lo que manda es si el último despliegue terminó bien.

### workers.dev y URL de versión

`wrangler.json` declara `workers_dev: false` y `preview_urls: false`. Cada `npx wrangler deploy` aplica lo que dice el archivo y pisa lo que se haya cambiado en el panel, así que estos valores se cambian solo en el archivo.

- `workers_dev: false` retira la dirección de workers.dev. Por workers.dev no pasan los ajustes de la zona, y el sitio quedaría servido por dos direcciones. Mientras no haya dominio propio, se puede dejar en `true` para ver el sitio; se pasa a `false` en el mismo Pull Request que declara el dominio.
- `preview_urls: false` evita que cada versión desplegada tenga su propia URL pública, que seguiría mostrando el contenido de esa versión después de sustituirla.

### Dominio propio y `www`

Un dominio propio de Worker exige que la zona `mabelrincon.pro` esté activa en Cloudflare, es decir, que Cloudflare administre su DNS. Es requisito previo de todo este apartado.

El Worker sirve `mabelrincon.pro` como dominio propio, declarado en `wrangler.json` dentro de `routes`, con `pattern` y `custom_domain: true`. Bastan esos dos campos: la zona se deduce del nombre, y no se escribe el ID de cuenta, el de zona ni ningún token. Con la declaración en el archivo, cada despliegue mantiene el dominio.

Cloudflare no crea un dominio propio sobre un nombre que ya tiene un CNAME: si la raíz tiene uno, hay que borrarlo antes. Al crearlo, Cloudflare añade a la zona un registro de tipo Worker, con proxy, y emite su certificado.

`www` no es un dominio propio del Worker. Redirige a la raíz con un 301, para que el sitio tenga una sola dirección, la de `site` en `astro.config.mjs`. Son dos piezas de la zona que viven fuera del repositorio:

- un registro AAAA `www` a `100::`, con proxy. `100::` no tiene destino: la regla responde antes de que la petición necesite un origen;
- una regla de redirección única «Redirigir de WWW a raíz», en **Rules**: filtro `http.host eq "www.mabelrincon.pro"`, destino dinámico `concat("https://mabelrincon.pro", http.request.uri.path)`, código 301 y cadena de consulta conservada. Filtra por nombre de host para cubrir `http://` y `https://`; la plantilla de patrón comodín solo cubre `https://` y pierde la consulta.

Se comprueba con:

```bash
curl -sSI 'https://www.mabelrincon.pro/contact/?x=1'
```

Tiene que responder 301 a `https://mabelrincon.pro/contact/?x=1`. La ruta se ajusta a la que tenga la página de contacto.

## Variables de compilación

Si el sitio se prerenderiza entero, las variables que use una página se leen en tiempo de compilación. Van en **Settings › Builds › Variables and secrets**, pestaña **Production**, no en **Runtime variables and secrets**: una variable de ejecución no llega al build y la página saldría con el valor por defecto.

Después de guardar, hay que comprobar que aparecen en la lista: el panel no siempre las guarda al primer intento.

Ninguna prevista todavía. Cuando entre la primera, se documenta aquí en una tabla con tres columnas: variable, contenido y qué pasa si falta.

## Variables de ejecución

Las leen las rutas de API al ejecutarse en el Worker, no durante el build. Se cargan en **Settings › Runtime variables and secrets**, pestaña **Production**, con tipo **Secret**, o con `npx wrangler secret put` seguido del nombre. Guardarlas en el panel despliega una versión nueva del Worker. Los valores se guardan en el gestor de contraseñas, salvo las claves que se generan para producción y no deben existir en ningún otro sitio.

Ninguna todavía. Se documentan aquí, con la misma tabla que las de compilación, al elegir el servicio de correo del formulario de contacto. Cada variable nueva se declara también en el esquema de `astro:env` en `astro.config.mjs`.

Las claves de producción no son las de desarrollo. Una copia de desarrollo que valga en producción convierte cualquier fuga local en una fuga de producción.

## Despliegue desde local

El build de Astro con el adaptador de Cloudflare copia `.dev.vars` a `dist/server/`. Un `npx wrangler deploy` sin opciones usa la configuración que genera el adaptador: sirve los assets de `dist/client` y sube como Worker solo los `.mjs`, así que `.dev.vars` no viaja.

No se despliega con `--config wrangler.json`. Si esa configuración declara `./dist` como carpeta de assets, esa carpeta contiene `dist/server/.dev.vars`, y los secretos locales se publicarían como archivo estático.

Esto se comprueba en este proyecto tras la migración a Astro, y otra vez al actualizar `wrangler` o el adaptador:

```bash
npx wrangler deploy --dry-run --outdir /tmp/mrb-web-dry-run
```

En la salida no puede aparecer `.dev.vars`. Workers Builds despliega con el mismo `npx wrangler deploy`, sin `--config`, y en su build no existe `.dev.vars`, que no está en el repositorio.

## Registros del Worker

Si `wrangler.json` activa Workers Logs con `observability.enabled: true`, Cloudflare guarda un registro de cada petición que ejecuta el Worker: las rutas de API y las peticiones que no encuentran un asset. Las páginas estáticas no lo ejecutan. Cada registro lleva la IP, la ubicación que Cloudflare deduce de ella, las cabeceras de la petición, la URL y el estado de la respuesta.

Si se activa, la política de privacidad tiene que recoger qué se guarda y durante cuánto tiempo. El plazo depende del plan y se comprueba en la documentación de Cloudflare al activarlo. Si cambia la retención o lo que se guarda, se revisa la política.

## Antes de conectar el formulario de contacto

El formulario recoge datos personales, así que antes de que entre en producción:

1. Política de privacidad publicada y enlazada desde el formulario: quién trata los datos, para qué, con qué base, cuánto tiempo, con qué encargados y con qué transferencias internacionales.
2. Contrato de encargo de Cloudflare y del servicio de correo localizados y guardados fuera del repositorio.
3. Seguimiento de aperturas y de clics desactivado en el servicio de correo, si la política dice que los envíos no se miden.

## Después de publicar en el dominio propio

Recorrer el sitio servido por mabelrincon.pro en una ventana limpia, con las herramientas de desarrollo abiertas: la portada sin interactuar y después todas las páginas del menú. En Aplicación, anotar cookies y almacenamiento; en Red, los dominios desde los que se carga algo. Lo observado tiene que coincidir con lo que dicen la política de privacidad y la decisión 3 de `docs/decisiones-reversibles.md`.

## Antes del primer envío de correo

SPF, DKIM y DMARC configurados en `mabelrincon.pro` si el remitente usa ese dominio. Sin ellos, los avisos del formulario acaban en spam o no llegan.
