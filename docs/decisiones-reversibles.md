# Decisiones reversibles y sus disparadores

Esta lista recoge decisiones tomadas a sabiendas de que pueden cambiar, con el hecho concreto que obligaría a revisarlas escrito de antemano. Se revisan cuando salta el disparador, no antes y no por intuición.

Cada entrada lleva su estado: **acordada** si ya está decidida, **propuesta** si falta confirmarla. Una propuesta no se aplica hasta que pasa a acordada en un Pull Request de `docs/`.

## 1. Alojamiento del sitio

**Estado.** Acordada.

**Decisión vigente.** Cloudflare Workers con assets estáticos, y funciones de servidor en el mismo Worker cuando hagan falta.

**Por qué.** Reúne DNS, CDN, certificado, alojamiento y funciones de servidor en un solo proveedor, con plan gratuito suficiente para un portfolio, y es la vía que la documentación de Astro cubre de forma oficial.

**Lo que no da.** Procesamiento exclusivo en la UE. La transferencia internacional se apoya en el Marco de Privacidad de Datos UE-EE. UU., con las cláusulas contractuales tipo del contrato de encargo como garantía subsidiaria, y así tiene que constar en la política de privacidad.

**Condiciones de portabilidad (propuestas).** Mientras se cumplan, cambiar de proveedor es cambiar el adaptador de Astro, el archivo de configuración del proveedor y el DNS. Si alguna se incumple, deja de ser una migración y pasa a ser una reescritura.

- El Worker solo sirve assets estáticos y ejecuta rutas de API.
- Las rutas de API no guardan estado en Cloudflare: nada de KV, D1, R2, Durable Objects ni colas.
- El código no usa APIs exclusivas de Workers fuera de la capa que las aísla en `src/lib`.

**Disparador.** Que el plan gratuito deje de cubrir el sitio, que Cloudflare cambie sus condiciones de forma que afecte a la política de privacidad, o que el sitio necesite algo que obligue a romper una condición de portabilidad.

**Qué se evalúa entonces.** Un proveedor europeo para sitios estáticos con funciones, como Bunny.net (Eslovenia) o Scaleway (Francia).

## 2. Arquitectura de islas

**Estado.** Acordada.

**Decisión vigente.** Astro genera como HTML estático todo lo que no necesita interacción: cabecera y navegación, Home, la imagen del Amstrad, los bloques de ITSM, desarrollo web e IA, About, el pie, y en general textos, enlaces e imágenes. Solo llevan JavaScript de cliente los componentes interactivos, y el primero es el formulario de Contact (`ContactForm.astro`), con validación en cliente, estado de envío y mensaje de éxito o error.

La interacción se escribe con un `<script>` propio dentro del componente `.astro`, sin framework de componentes. Astro procesa y empaqueta ese script y solo lo carga en las páginas que usan el componente. En sentido estricto no es una isla de Astro, porque las directivas `client:*` son para componentes de framework, pero cumple lo mismo: el JavaScript se limita a la pieza que lo necesita.

**Por qué.** Un portfolio es sobre todo contenido. Sin JavaScript de cliente, las páginas cargan antes, funcionan sin scripts y tienen menos superficie de fallo. Para un formulario, un framework añadiría su runtime, una integración y una dependencia más sin aportar nada que no haga un script.

**Lo que trae consigo.**

- El formulario funciona sin JavaScript: es un `<form method="post" action="/api/contact">` normal, y el script lo mejora. El endpoint acepta datos de formulario y, si la petición no viene del script, responde con una redirección a la página de éxito o de error.
- La validación de verdad y la protección anti-spam se hacen en el endpoint. La validación en cliente es una ayuda para quien escribe, no una protección.
- Las páginas se prerenderizan y solo `src/pages/api/contact.ts` se ejecuta bajo demanda, con `export const prerender = false`.
- Las interacciones futuras pequeñas siguen la misma vía: un menú móvil con `<details>` o un script corto, un carrusel con CSS. Un selector de tema necesita un script en línea en el `<head>`, que se ejecute antes de pintar, para que la página no aparezca primero con el tema equivocado.

**Disparador de revisión.** Que aparezca una funcionalidad interactiva que atraviese varias páginas, comparta estado entre componentes o tenga suficiente lógica de interfaz como para que un script propio sea difícil de mantener; la demo de IA es la candidata previsible. Entonces entra Svelte con `@astrojs/svelte`, solo para esa parte y no para todo el sitio, y se actualiza este apartado.

## 3. Sitio sin aviso de cookies

**Estado.** Propuesta.

**Decisión propuesta.** La web no muestra aviso de cookies. Si el sitio usa alguna cookie, todas son técnicas o necesarias, y la política de privacidad, o una política de cookies propia si hiciera falta, explica cuáles son y por qué no hay aviso.

**Por qué.** La guía de la AEPD sobre cookies exime de consentimiento a las cookies técnicas o necesarias. Un aviso con un único botón de aceptar, sin nada que rechazar, es un patrón que la misma guía califica de engañoso.

**Condiciones.** La decisión se cae en cuanto se rompa cualquiera. Si ocurre, el aviso se implanta antes de desplegar el cambio.

- No entra ninguna herramienta de medición que instale cookies o identificadores persistentes.
- No se incrusta ningún recurso de terceros: ni Google Fonts, ni vídeos, ni mapas, ni píxeles, ni botones de redes sociales, ni widgets de mensajería. Las tipografías se sirven desde el propio sitio.
- Los enlaces a LinkedIn y GitHub son enlaces simples, sin widget ni script.
- El formulario de contacto no incrusta scripts de terceros: llama a la ruta de API propia, y es el servidor el que habla con el servicio de correo.
- Si se quiere protección antispam de terceros, como Turnstile, se comprueba antes qué guarda en el dispositivo y se revisa esta decisión.

**Disparador de revisión.** Además de romper una condición, que la AEPD cambie su criterio sobre las cookies exentas.

## 4. Análisis de código con CodeQL

**Estado.** Propuesta.

**Decisión propuesta.** Desactivado mientras el sitio sea estático y no reciba entradas de usuario. Se activa en modo avanzado, con un workflow propio en `.github/workflows/codeql.yml` y las acciones fijadas por SHA, en un Pull Request anterior al que añada la primera ruta de API, para que el análisis ya esté en `main` cuando entre.

**Por qué.** En un sitio estático sin entradas no aporta y solo añade ruido en la lista de checks. Con una ruta que recibe datos de un formulario, sí. En modo avanzado, la configuración vive en el repositorio, donde se puede revisar; en modo por defecto vive en el panel. Si el modo por defecto estuviera activo, GitHub rechazaría los análisis del workflow.

**Disparador.** El Pull Request del endpoint del formulario de contacto.

**Disparador de revisión, una vez activo.** Que el sitio deje de recibir entrada externa, o que los falsos positivos obliguen a ajustar las consultas.
