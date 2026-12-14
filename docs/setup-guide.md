# Development environment setup

How to set up the mrb-web development environment from scratch, on Linux.

You are done when you can clone, install, start the server, make a signed commit and see it verified.

**Status.** This guide describes the target environment: Astro, Tailwind v4, Node 24 and a Dev Container on Podman. While the site is still the initial static version, only sections 1 and 2 and the Git parts of sections 3 and 5 apply. The npm and Dev Container steps come in with the Astro migration and the Dev Container. Once the guide has been run end to end, the machine and versions it was verified on are recorded here.

## 1. Prerequisites

Installed on the host, not in the container.

| Tool         | Purpose               | Notes                             |
| ------------ | --------------------- | --------------------------------- |
| Git          | Version control       | Always runs on the host           |
| Node via nvm | Run npm on the host   | Version pinned by .nvmrc          |
| Podman       | Dev Container engine  | Rootless                          |
| VS Code      | Editor                | With the Dev Containers extension |
| pre-commit   | Secret detection hook | Installs gitleaks on its own      |
| gh           | GitHub CLI            | Optional but recommended          |

If the machine already has these tools from another project, there is no need to reinstall them: just check the versions.

### Install nvm and Node

```bash
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | bash
```

Close and reopen the terminal. Then, inside the cloned repository, nvm reads the version from .nvmrc:

```bash
nvm install
nvm use
```

### Install pre-commit

```bash
sudo apt install pipx
pipx install pre-commit
```

There is no need to install gitleaks: pre-commit downloads and builds the version pinned in .pre-commit-config.yaml. That build needs network access to proxy.golang.org.

### Install gh

The Ubuntu package lags several versions behind and has known incompatibilities with the GitHub API. Install it from the official repository:

```bash
sudo mkdir -p -m 755 /etc/apt/keyrings
wget -qO- https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null
sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
sudo apt update
```

On machines with Ubuntu Pro, the ESM repository has higher priority and apt would still install the old version. Pin the preference:

```bash
sudo tee /etc/apt/preferences.d/github-cli > /dev/null <<'EOF'
Package: gh
Pin: origin cli.github.com
Pin-Priority: 600
EOF
apt policy gh
sudo apt install gh -y
```

The candidate must be the version from cli.github.com.

## 2. Machine configuration

This does not live in the repository: it is done once per machine and is not versioned. This is the only place in the documentation where these commands appear.

If the machine is already configured this way for another project, this section is done: the configuration is global. Just check the identity with `git var GIT_AUTHOR_IDENT` and go to "Add your key to the allowed signers file", which is specific to this repository.

### Git identity

In a public repository, every commit exposes the author's email. Use your GitHub noreply email so your real address is not published. You can find it in your account settings, under Emails.

```bash
git config --global user.name "Your Name"
git config --global user.email "NUMBER+username@users.noreply.github.com"
```

Replace both values with your own before running the commands: the placeholders are not meant to be copied as they are. Check the result:

```bash
git var GIT_AUTHOR_IDENT
```

It must show your name and your noreply email. If Git ever replies "Author identity unknown" and suggests `git config --global user.email "you@example.com"`, do not run those commands: they are example values and would replace your real identity.

### SSH key and commit signing

Each machine needs its own key.

```bash
ssh-keygen -t ed25519 -C "your-machine"
cat ~/.ssh/id_ed25519.pub
```

That key is registered on GitHub **twice**: as an authentication key and as a signing key. They are two separate entries in the account settings, and both are needed.

```bash
git config --global gpg.format ssh
git config --global user.signingkey ~/.ssh/id_ed25519.pub
git config --global commit.gpgsign true
```

### Other options

```bash
git config --global pull.rebase false
git config --global fetch.prune true
```

The first one stops a careless pull from rebasing on its own, which the policy forbids. The second one cleans up references to branches already deleted on the server.

### Add your key to the allowed signers file

For Git to verify signatures locally, each machine's key has to be in .github/allowed_signers, one line per key in this format:

```text
YOUR_EMAIL namespaces="git" ssh-ed25519 AAAA... machine-comment
```

The `identity` pre-commit hook rejects any commit whose email is not in `.github/allowed_signers`. It reads the file from your working copy, so a new machine's line is added in the first commit made from it, on a branch and with its pull request like any other change.

### VS Code

Open the command palette with Ctrl+Shift+P, search for "Preferences: Open User Settings (JSON)" and add:

```json
"dev.containers.dockerPath": "podman",
"dev.containers.copyGitConfig": false,
"dev.containers.gitCredentialHelperConfigLocation": "none"
```

The last two are deliberate: they stop VS Code from copying your Git identity and credentials into the container. Git runs on the host.

## 3. Clone and install

```bash
mkdir -p ~/dev && cd ~/dev
git clone git@github.com:MabelRincon/mrb-web.git
cd mrb-web
nvm install
npm ci --ignore-scripts
```

`nvm install` and `npm ci` come in with the Astro migration: until then the repository has no .nvmrc or package.json.

Then, two settings per clone:

```bash
git config --local gpg.ssh.allowedSignersFile .github/allowed_signers
pre-commit install
```

The first one points Git to the repository's allowed signers file. The second one activates the hook: the first time, it downloads and builds gitleaks, which can take a couple of minutes.

## 4. The Dev Container

In VS Code, with the repository folder open: Ctrl+Shift+P and "Dev Containers: Reopen in Container".

The first time, it downloads the image and installs the dependencies. When it finishes, the bottom-left corner shows the container name.

Checks inside the container:

```bash
whoami
id -u
node -v
npm -v
```

Expected: node, 1000, Node in the 24 series and npm in the 11 series. If the user comes out as root or files show up as owned by nobody, the user mapping has not worked.

Committing inside the container fails because there is no Git identity. That is the intended behaviour, not a bug.

## 5. Final check

If these five steps work, the environment is ready. Before the Astro migration, skip steps one and two.

**One. Start the server.** From inside the container:

```bash
npm run dev
```

Open localhost:4321 in the host's browser. The page must load.

**Two. The three CI commands.**

```bash
npm run format:check
npm run check
npm run build
```

**Three. A signed commit.** From the host, never from the container:

```bash
git switch -c chore/environment-check
git commit --allow-empty -m "chore: check commit signing on this machine"
git log --format='%h %G? %ae %s' -1
```

The second column must be a G and the third one your noreply email. If it shows N, signing is not active; if it shows E, your key is missing from the allowed signers file. If the commit is never created because the `identity` hook rejects it, your email is not in `.github/allowed_signers` yet: add your line in your working copy, as explained in "Add your key to the allowed signers file", and repeat the step.

**Four. Clean up the test.**

```bash
git switch main
git branch -D chore/environment-check
```

**Five. Check the history.**

```bash
git log --format='%h %G? %s' --first-parent -8
```

Merge commits created by GitHub show up with E: they are signed with GitHub's PGP key, which is not in the allowed signers file. That is expected and needs no fixing.

## 6. Day to day

Git and commits happen on the host. Development happens inside the container.

Before opening a pull request, run the three commands from step two. They are the same ones CI runs.

Local secrets go in .dev.vars, copied from .dev.vars.example. That file is ignored and never pushed. Every new key also has to be declared in the astro:env schema in astro.config.mjs.

## 7. What is in the repository

| Path           | What it is                                              |
| -------------- | ------------------------------------------------------- |
| src/           | The site: pages, components and styles. Source of truth |
| public/        | Files served as they are, such as the local image       |
| wrangler.json  | Cloudflare deployment configuration                     |
| .devcontainer/ | Dev Container definition                                |
| .github/       | Allowed signers file and CI workflows                   |
| docs/          | Setup guide, Git policy, deployment and decisions       |

The src/, wrangler.json and .devcontainer/ paths appear with the Astro migration and the Dev Container.
