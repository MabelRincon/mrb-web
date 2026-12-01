# Guía de instalación del entorno

Cómo montar el entorno de desarrollo de mrb-web desde cero, en Linux.

Termina cuando puedas clonar, instalar, arrancar el servidor, hacer un commit firmado y verlo verificado.

**Estado.** La guía describe el entorno objetivo: Astro, Tailwind v4, Node 24 y Dev Container sobre Podman. Mientras el sitio siga siendo la versión estática inicial, solo aplican los apartados 1, 2 y la parte de Git del 3 y del 5. Los pasos de npm y del Dev Container entran con la migración a Astro y con el Dev Container. Cuando se ejecute de principio a fin, se anota aquí la máquina y las versiones con las que se verificó.

## 1. Requisitos previos

Se instalan en el host, no en el contenedor.

| Herramienta  | Para qué                      | Notas                           |
| ------------ | ----------------------------- | ------------------------------- |
| Git          | Control de versiones          | Se ejecuta siempre en el host   |
| Node por nvm | Ejecutar npm en el host       | La versión la fija .nvmrc       |
| Podman       | Motor del Dev Container       | Rootless                        |
| VS Code      | Editor                        | Con la extensión Dev Containers |
| pre-commit   | Hook de detección de secretos | Instala gitleaks por su cuenta  |
| gh           | Cliente de GitHub             | Opcional pero recomendado       |

Si la máquina ya tiene estas herramientas por otro proyecto, no hay que reinstalarlas: basta con comprobar las versiones.

### Instalar nvm y Node

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | bash
```

Cierra y abre el terminal. Después, dentro del repositorio ya clonado, nvm lee la versión del archivo .nvmrc:

```bash
nvm install
nvm use
```

### Instalar pre-commit

```bash
sudo apt install pipx
pipx install pre-commit
```

gitleaks no hace falta instalarlo: pre-commit descarga y compila la versión fijada en .pre-commit-config.yaml. Esa compilación necesita red hacia proxy.golang.org.

### Instalar gh

El paquete de Ubuntu va varias versiones por detrás y arrastra incompatibilidades con la API de GitHub. Se instala desde el repositorio oficial:

```bash
sudo mkdir -p -m 755 /etc/apt/keyrings
wget -qO- https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null
sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
sudo apt update
```

En máquinas con Ubuntu Pro, el repositorio de ESM tiene más prioridad y apt seguiría instalando la versión antigua. Hace falta fijar la preferencia:

```bash
sudo tee /etc/apt/preferences.d/github-cli > /dev/null <<'FIN'
Package: gh
Pin: origin cli.github.com
Pin-Priority: 600
FIN
apt policy gh
sudo apt install gh -y
```

El candidato debe ser la versión de cli.github.com.

## 2. Configuración de máquina

Esto no vive en el repositorio: se hace una vez por máquina y no se versiona. Es el único sitio de la documentación donde aparecen estos comandos.

Si la máquina ya está configurada así para otro proyecto, este apartado está hecho: la configuración es global. Solo hay que comprobar la identidad con `git var GIT_AUTHOR_IDENT` y pasar al apartado «Añadir tu clave al archivo de firmantes», que sí es propio de este repositorio.

### Identidad de Git

En un repositorio público, cada commit expone el email del autor. Usa el email noreply de GitHub para no publicar tu dirección real. Lo encuentras en la configuración de tu cuenta, en el apartado de email.

```bash
git config --global user.name "Tu Nombre"
git config --global user.email "NUMERO+usuario@users.noreply.github.com"
```

Sustituye los dos valores por los tuyos antes de ejecutar las órdenes: los marcadores no se copian tal cual. Comprueba el resultado:

```bash
git var GIT_AUTHOR_IDENT
```

Tiene que mostrar tu nombre y tu correo noreply. Si en algún momento Git responde «Author identity unknown» y sugiere `git config --global user.email "you@example.com"`, no ejecutes esas órdenes: son valores de ejemplo y sustituirían tu identidad real.

### Clave SSH y firma de commits

Cada máquina necesita su propia clave.

```bash
ssh-keygen -t ed25519 -C "tu-maquina"
cat ~/.ssh/id_ed25519.pub
```

Esa clave se registra en GitHub **dos veces**: como clave de autenticación y como clave de firma. Son dos entradas separadas en la configuración de la cuenta, y hacen falta las dos.

```bash
git config --global gpg.format ssh
git config --global user.signingkey ~/.ssh/id_ed25519.pub
git config --global commit.gpgsign true
```

### Otras opciones

```bash
git config --global pull.rebase false
git config --global fetch.prune true
```

La primera evita que un pull distraído rebase por su cuenta, que está prohibido por la política. La segunda limpia las referencias a ramas ya borradas en el servidor.

### Añadir tu clave al archivo de firmantes

Para que Git pueda verificar las firmas en local, la clave de cada máquina tiene que estar en .github/allowed_signers, una línea por clave con este formato:

```text
TU_EMAIL namespaces="git" ssh-ed25519 AAAA... comentario-de-la-maquina
```

El hook `identidad` de pre-commit rechaza cualquier commit cuyo correo no esté en `.github/allowed_signers`. Lee el archivo de tu copia de trabajo, así que la línea de una máquina nueva se añade en el primer commit que se haga desde ella, en una rama y con su pull request como cualquier otro cambio.

### VS Code

Abre la paleta con Ctrl+Shift+P, busca "Preferences: Open User Settings (JSON)" y añade:

```json
"dev.containers.dockerPath": "podman",
"dev.containers.copyGitConfig": false,
"dev.containers.gitCredentialHelperConfigLocation": "none"
```

Los dos últimos son deliberados: impiden que VS Code copie tu identidad de Git y tus credenciales al contenedor. Git se ejecuta en el host.

## 3. Clonar e instalar

```bash
mkdir -p ~/dev && cd ~/dev
git clone git@github.com:MabelRincon/mrb-web.git
cd mrb-web
nvm install
npm ci --ignore-scripts
```

`nvm install` y `npm ci` entran con la migración a Astro: hasta entonces el repositorio no tiene .nvmrc ni package.json.

Después, dos configuraciones por clon:

```bash
git config --local gpg.ssh.allowedSignersFile .github/allowed_signers
pre-commit install
```

La primera apunta Git al archivo de firmantes del repositorio. La segunda activa el hook: la primera vez descarga y compila gitleaks, lo que puede tardar un par de minutos.

## 4. El Dev Container

En VS Code, con la carpeta del repositorio abierta: Ctrl+Shift+P y "Dev Containers: Reopen in Container".

La primera vez descarga la imagen e instala las dependencias. Cuando termine, la esquina inferior izquierda muestra el nombre del contenedor.

Comprobaciones dentro del contenedor:

```bash
whoami
id -u
node -v
npm -v
```

Esperado: node, 1000, Node en la serie 24 y npm en la 11. Si el usuario sale como root o los archivos aparecen como nobody, el mapeo de usuario no ha funcionado.

Commitear dentro del contenedor falla por falta de identidad de Git. Es el comportamiento buscado, no un error.

## 5. Comprobación final

Si estos cinco pasos funcionan, el entorno está montado. Antes de la migración a Astro, se saltan el uno y el dos.

**Uno. Arrancar el servidor.** Desde dentro del contenedor:

```bash
npm run dev
```

Abre localhost:4321 en el navegador del host. Debe cargar la página.

**Dos. Los tres comandos de la CI.**

```bash
npm run format:check
npm run check
npm run build
```

**Tres. Un commit firmado.** Desde el host, nunca desde el contenedor:

```bash
git switch -c chore/prueba-entorno
git commit --allow-empty -m "chore: comprueba la firma en esta maquina"
git log --format='%h %G? %ae %s' -1
```

La segunda columna tiene que ser una G y la tercera tu correo noreply. Si sale N, la firma no está activa; si sale E, falta tu clave en el archivo de firmantes. Si el commit no llega a crearse porque lo rechaza el hook `identidad`, tu correo todavía no está en `.github/allowed_signers`: añade tu línea en tu copia, como explica «Añadir tu clave al archivo de firmantes», y repite el paso.

**Cuatro. Limpiar la prueba.**

```bash
git switch main
git branch -D chore/prueba-entorno
```

**Cinco. Verificar el historial.**

```bash
git log --format='%h %G? %s' --first-parent -8
```

Los commits de fusión creados por GitHub salen con E: van firmados con la clave PGP de GitHub, que no está en el archivo de firmantes. Es lo esperado y no hay que arreglarlo.

## 6. El día a día

Git y los commits van en el host. El desarrollo, dentro del contenedor.

Antes de abrir un pull request, los tres comandos del paso dos. Es lo mismo que ejecuta la CI.

Los secretos locales van en .dev.vars, copiando .dev.vars.example. Ese archivo está ignorado y nunca se sube. Cada clave nueva tiene que declararse además en el esquema de astro:env en astro.config.mjs.

## 7. Qué hay en el repositorio

| Ruta             | Qué es                                                    |
| ---------------- | --------------------------------------------------------- |
| src/             | El sitio: páginas, componentes y estilos. Fuente de verdad |
| public/          | Archivos que se sirven tal cual, como la imagen local      |
| wrangler.json    | Configuración de despliegue en Cloudflare                  |
| .devcontainer/   | Definición del Dev Container                               |
| .github/         | Archivo de firmantes y workflows de la CI                  |
| docs/            | Guía, política de Git, despliegue y decisiones reversibles |

Las rutas src/, wrangler.json y .devcontainer/ aparecen con la migración a Astro y el Dev Container.
