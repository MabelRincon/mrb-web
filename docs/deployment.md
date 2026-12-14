# Deployment

**Status.** The project does not exist on Cloudflare yet. This document records the planned configuration and the things that must not be forgotten because nothing else would catch them. Each section moves from "planned" to "verified", with the date, once it is done in this project.

## The Cloudflare project

Worker `mrb-web`, in the personal Cloudflare account, connected through Workers Builds to the `MabelRincon/mrb-web` repository, with `main` as the production branch: every push to `main` builds and deploys. It is served at `https://mabelrincon.pro`, with `www` redirected to the apex (see "Custom domain and `www`").

The result of each deployment shows up on GitHub as the "Workers Builds: mrb-web" check on the `main` commit, with the deployed `Version ID`, so it can be looked up without opening the dashboard:

```bash
gh api repos/MabelRincon/mrb-web/commits/<sha>/check-runs
```

The Worker name must match `name` in `wrangler.json`. If they differ, the build fails.

The "Cloudflare Workers and Pages" GitHub app is installed with access to this repository only, not to the whole account.

Configuration under **Settings › Builds**:

| Field             | Value                 |
| ----------------- | --------------------- |
| Production branch | `main`                |
| Build command     | `npm run build`       |
| Deploy command    | `npx wrangler deploy` |
| Root directory    | `/`                   |

In the initial static version, before the Astro migration, there is no build command: `wrangler.json` declares the folder holding the HTML, CSS and image as the assets folder, and Workers Builds only runs the deploy.

Preview builds are off. With them, every push to any other branch, Dependabot's included, would be built and deployed as a preview with code that has not been through a pull request yet.

### The deployment token

Workers Builds deploys with a user token created when the repository is connected, which lives under **My Profile › API Tokens**. If the token is deleted or revoked, deployments fail at the deploy stage. It is replaced with **Create new token** under **Settings › Builds**.

The dashboard may show "Configured API token unavailable" even when the token works. What counts is whether the last deployment succeeded.

### workers.dev and version URLs

`wrangler.json` declares `workers_dev: false` and `preview_urls: false`. Every `npx wrangler deploy` applies what the file says and overwrites anything changed in the dashboard, so these values are only changed in the file.

- `workers_dev: false` removes the workers.dev address. Zone settings do not apply on workers.dev, and the site would be served from two addresses. Until there is a custom domain it can stay `true` to view the site; it goes to `false` in the same pull request that declares the domain.
- `preview_urls: false` stops every deployed version from getting its own public URL, which would keep serving that version's content after it has been replaced.

### Custom domain and `www`

A Worker custom domain requires the `mabelrincon.pro` zone to be active on Cloudflare, that is, Cloudflare must manage its DNS. This is a prerequisite for this whole section.

The Worker serves `mabelrincon.pro` as a custom domain, declared in `wrangler.json` under `routes`, with `pattern` and `custom_domain: true`. Those two fields are enough: the zone is inferred from the name, and no account ID, zone ID or token is written down. With the declaration in the file, every deployment keeps the domain.

Cloudflare will not create a custom domain on a hostname that already has a CNAME: if the apex has one, it must be deleted first. When the domain is created, Cloudflare adds a proxied Worker-type record to the zone and issues its certificate.

`www` is not a custom domain of the Worker. It redirects to the apex with a 301, so the site has a single address, the one in `site` in `astro.config.mjs`. These are two zone settings that live outside the repository:

- a proxied AAAA record `www` pointing to `100::`. `100::` goes nowhere: the rule responds before the request needs an origin;
- a single redirect rule, "Redirect WWW to apex", under **Rules**: filter `http.host eq "www.mabelrincon.pro"`, dynamic target `concat("https://mabelrincon.pro", http.request.uri.path)`, status 301 and query string preserved. It filters on the hostname to cover both `http://` and `https://`; the wildcard pattern template only covers `https://` and drops the query string.

To check it:

```bash
curl -sSI 'https://www.mabelrincon.pro/contact/?x=1'
```

It must respond 301 to `https://mabelrincon.pro/contact/?x=1`. Adjust the path to whatever the contact page ends up being.

## Build variables

If the whole site is prerendered, any variable a page uses is read at build time. They go under **Settings › Builds › Variables and secrets**, **Production** tab, not under **Runtime variables and secrets**: a runtime variable never reaches the build, and the page would ship with the default value.

After saving, check that they appear in the list: the dashboard does not always save them on the first try.

None planned yet. When the first one comes in, it is documented here in a three-column table: variable, content, and what happens if it is missing.

## Runtime variables

API routes read them when they run in the Worker, not during the build. They are set under **Settings › Runtime variables and secrets**, **Production** tab, with type **Secret**, or with `npx wrangler secret put` followed by the name. Saving them in the dashboard deploys a new version of the Worker. Values are kept in the password manager, except for keys generated for production that must not exist anywhere else.

None yet. They are documented here, with the same table as the build variables, once the email service for the contact form is chosen. Every new variable is also declared in the `astro:env` schema in `astro.config.mjs`.

Production keys are not the development keys. A development copy that works in production turns any local leak into a production leak.

## Deploying from a local machine

The Astro build with the Cloudflare adapter copies `.dev.vars` into `dist/server/`. A plain `npx wrangler deploy` uses the configuration generated by the adapter: it serves the assets from `dist/client` and uploads only the `.mjs` files as the Worker, so `.dev.vars` does not travel.

Never deploy with `--config wrangler.json`. If that configuration declares `./dist` as the assets folder, that folder contains `dist/server/.dev.vars`, and local secrets would be published as a static file.

This is checked in this project after the Astro migration, and again whenever `wrangler` or the adapter is updated:

```bash
npx wrangler deploy --dry-run --outdir /tmp/mrb-web-dry-run
```

`.dev.vars` must not appear in the output. Workers Builds deploys with the same `npx wrangler deploy`, without `--config`, and `.dev.vars` does not exist in its build because it is not in the repository.

## Worker logs

If `wrangler.json` turns on Workers Logs with `observability.enabled: true`, Cloudflare keeps a log of every request the Worker runs: API routes and requests that do not match an asset. Static pages do not run it. Each log entry includes the IP, the location Cloudflare derives from it, the request headers, the URL and the response status.

If it is turned on, the privacy policy has to state what is kept and for how long. The retention period depends on the plan and is checked in the Cloudflare documentation when turning it on. If the retention or the logged data changes, the policy is reviewed.

## Before connecting the contact form

The form collects personal data, so before it goes into production:

1. Privacy policy published and linked from the form: who processes the data, why, on what legal basis, for how long, with which processors and with which international transfers.
2. Data processing agreements for Cloudflare and the email service located and stored outside the repository.
3. Open and click tracking turned off in the email service, if the policy says messages are not tracked.

## After going live on the custom domain

Walk through the site served from mabelrincon.pro in a clean window with the developer tools open: the home page without interacting, then every page in the menu. Under Application, note cookies and storage; under Network, every domain anything is loaded from. What you see must match the privacy policy and decision 3 in `docs/reversible-decisions.md`.

## Before the first email is sent

SPF, DKIM and DMARC set up on `mabelrincon.pro` if the sender uses that domain. Without them, form notifications end up in spam or never arrive.
