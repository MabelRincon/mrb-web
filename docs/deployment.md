# Deployment

**Status.** The static version has been live at `https://mabelrincon.pro` since 14 December 2026. This document records how it is set up and the things that must not be forgotten because nothing else would catch them. Each section says whether it is verified, with the date, or still planned for the Astro migration.

## The zone

Verified on 14 December 2026.

- **Registrar:** Name.com. Auto-renewal, WHOIS privacy and transfer lock are on. The domain stays registered there: only its DNS moved to Cloudflare.
- **DNS:** the `mabelrincon.pro` zone, on the Free plan of the personal Cloudflare account, with nameservers `rustam.ns.cloudflare.com` and `savanna.ns.cloudflare.com`.
- **DNSSEC:** off. It was off at Name.com before the move, which is why the nameservers could be changed without the domain going dark. Turning it on now means enabling it in Cloudflare and then adding the DS record that Cloudflare provides at Name.com.
- **Records:** the Worker record that Cloudflare creates for the custom domain, and the `www` AAAA record described in "Custom domain and `www`". The three `A` records of the Name.com parking page (apex, `www` and the `*` wildcard) were deleted when the zone was created. There is no MX record: the domain receives no email.

### AI crawler settings

Set when the zone was created. They live in the zone, not in the repository.

| Setting                      | Value | Why                                                                       |
| ---------------------------- | ----- | ------------------------------------------------------------------------- |
| Search                       | Allow | A portfolio should be found, AI search included.                          |
| Training                     | Block | Content is not offered for training AI models.                            |
| Agents and Personal Agents   | Allow | An assistant acting for a person, such as a recruiter, can read the site. |
| Bot Preference Sync          | On    | Cloudflare prepends these preferences to `robots.txt`.                    |
| Share site and page insights | Off   | Nothing about the site is shared without a reason.                        |

"Share site and page insights" is checked under **Agent Readiness**, reachable from the **Manage setting** link on the zone overview.

## The Cloudflare project

Verified on 14 December 2026.

Worker `mrb-web`, in the personal Cloudflare account, connected through Workers Builds to the `MabelRincon/mrb-web` repository, with `main` as the production branch: every push to `main` deploys. It is served at `https://mabelrincon.pro`, with `www` redirected to the apex (see "Custom domain and `www`").

The result of each deployment shows up on GitHub as the "Workers Builds: mrb-web" check on the `main` commit, with the deployed `Version ID`, so it can be looked up without opening the dashboard:

```bash
gh api repos/MabelRincon/mrb-web/commits/<sha>/check-runs
```

The Worker name must match `name` in `wrangler.json`. If they differ, the build fails.

The "Cloudflare Workers and Pages" GitHub app is installed on the personal account with **Only select repositories** and access to `mrb-web` only. It has read and write access to administration, checks, code, deployments and pull requests on that repository, which is why it must not be given access to any other.

Configuration under **Settings › Builds**:

| Field             | Value                 |
| ----------------- | --------------------- |
| Production branch | `main`                |
| Build command     | None                  |
| Deploy command    | `npx wrangler deploy` |
| Root directory    | `/`                   |

The static version has no build command: `wrangler.json` declares `public/` as the assets folder and Workers Builds only runs the deploy. With the Astro migration, the build command becomes `npm run build`.

**Builds for Preview branches** is off, under the **Previews Base** tab of **Settings › Builds**. With it on, every push to any other branch, Dependabot's included, would be built with code that has not been through a pull request yet.

Right after the project was created, **Settings › Builds** showed "Error fetching GitHub User or Organization details", and the **Manage** button next to the repository disappeared. The app installation on GitHub was correct. If a deployment from `main` ever fails, check first that the app is still installed with access to `mrb-web`.

### The deployment token

Workers Builds deploys with the user token `mrb-web Workers Builds`, created when the repository was connected, which lives under **My Profile › API Tokens**. If the token is deleted or revoked, deployments fail at the deploy stage. It is replaced with **Create new token** under **Settings › Builds**.

The dashboard may show "Configured API token unavailable" even when the token works. What counts is whether the last deployment succeeded.

### workers.dev and version URLs

`wrangler.json` declares `workers_dev: false` and `preview_urls: false`. Every `npx wrangler deploy` applies what the file says and overwrites anything changed in the dashboard, so these values are only changed in the file. The same goes for `compatibility_date`.

- `workers_dev: false` keeps the Worker off the account's workers.dev subdomain. Zone settings do not apply on workers.dev, and the site would be served from two addresses.
- `preview_urls: false` stops every deployed version from getting its own public URL, which would keep serving that version's content after it has been replaced.

### Custom domain and `www`

A Worker custom domain requires the zone to be active on Cloudflare, which it is.

The Worker serves `mabelrincon.pro` as a custom domain, declared in `wrangler.json` under `routes`, with `pattern` and `custom_domain: true`. Those two fields are enough: the zone is inferred from the name, and no account ID, zone ID or token is written down. With the declaration in the file, every deployment keeps the domain.

Cloudflare will not create a custom domain on a hostname that already has a CNAME: if the apex ever gets one, it must be deleted first.

`www` is not a custom domain of the Worker. It redirects to the apex with a 301, so the site has a single address. These are two zone settings that live outside the repository:

- a proxied AAAA record `www` pointing to `100::`. `100::` goes nowhere: the rule responds before the request needs an origin;
- the single redirect rule "Redirect WWW to apex", under **Rules**: custom filter `http.host eq "www.mabelrincon.pro"`, dynamic target `concat("https://mabelrincon.pro", http.request.uri.path)`, status 301 and query string preserved. It filters on the hostname to cover both `http://` and `https://`; the "Redirect from WWW to root" template only covers `https://` and drops the query string.

To check it:

```bash
curl -sS -o /dev/null -w '%{http_code} %{redirect_url}\n' 'https://www.mabelrincon.pro/contact.html?x=1'
curl -sS -o /dev/null -w '%{http_code} %{redirect_url}\n' 'http://www.mabelrincon.pro/'
```

They must respond 301 to `https://mabelrincon.pro/contact.html?x=1` and to `https://mabelrincon.pro/`.

### What the site serves

Only `public/` is published. To check that the site responds and serves nothing else:

```bash
for p in / /about.html /contact.html /amstrad.avif /docs/git-policy.md /wrangler.json; do
  printf '%-22s ' "$p"; curl -sS -o /dev/null -w '%{http_code} %{redirect_url}\n' "https://mabelrincon.pro$p"
done
```

Expected: 200 for `/` and `/amstrad.avif`; 307 from `/about.html` and `/contact.html` to `/about` and `/contact`, because Cloudflare serves HTML pages without the extension; 404 for `/docs/git-policy.md` and `/wrangler.json`. There is no 404 page yet: unknown paths return an empty 404.

## Build variables

They go under **Settings › Builds › Variables and secrets**, **Production** tab, not under **Runtime variables and secrets**: a runtime variable never reaches the build. After saving, check that they appear in the list: the dashboard does not always save them on the first try.

| Variable                | Content | If it is missing                                                      |
| ----------------------- | ------- | --------------------------------------------------------------------- |
| `WRANGLER_SEND_METRICS` | `false` | Wrangler sends anonymous usage telemetry to Cloudflare on every build |

To check it: the build log of a deployment must not contain the line "Cloudflare collects anonymous telemetry".

Once the site is prerendered by Astro, any variable a page uses is also read at build time and goes in this table.

## Runtime variables

API routes read them when they run in the Worker, not during the build. They are set under **Settings › Runtime variables and secrets**, **Production** tab, with type **Secret**, or with `npx wrangler secret put` followed by the name. Saving them in the dashboard deploys a new version of the Worker. Values are kept in the password manager, except for keys generated for production that must not exist anywhere else.

None yet. They are documented here, with the same table as the build variables, once the email service for the contact form is chosen. Every new variable is also declared in the `astro:env` schema in `astro.config.mjs`.

Production keys are not the development keys. A development copy that works in production turns any local leak into a production leak.

## Deploying from a local machine

Planned for the Astro migration.

The Astro build with the Cloudflare adapter copies `.dev.vars` into `dist/server/`. A plain `npx wrangler deploy` uses the configuration generated by the adapter: it serves the assets from `dist/client` and uploads only the `.mjs` files as the Worker, so `.dev.vars` does not travel.

Never deploy with `--config wrangler.json`. If that configuration declares `./dist` as the assets folder, that folder contains `dist/server/.dev.vars`, and local secrets would be published as a static file.

This is checked in this project after the Astro migration, and again whenever `wrangler` or the adapter is updated:

```bash
npx wrangler deploy --dry-run --outdir /tmp/mrb-web-dry-run
```

`.dev.vars` must not appear in the output. Workers Builds deploys with the same `npx wrangler deploy`, without `--config`, and `.dev.vars` does not exist in its build because it is not in the repository.

## Worker logs

Off, verified on 14 December 2026: Logs, Traces and Issues are off under **Settings › Observability**.

If `wrangler.json` turns on Workers Logs with `observability.enabled: true`, Cloudflare keeps a log of every request the Worker runs: API routes and requests that do not match an asset. Each log entry includes the IP, the location Cloudflare derives from it, the request headers, the URL and the response status. If it is turned on, the privacy policy has to state what is kept and for how long. The retention period depends on the plan and is checked in the Cloudflare documentation when turning it on.

## Before connecting the contact form

The form collects personal data, so before it goes into production:

1. Privacy policy published and linked from the form: who processes the data, why, on what legal basis, for how long, with which processors and with which international transfers.
2. Data processing agreements for Cloudflare and the email service located and stored outside the repository.
3. Open and click tracking turned off in the email service, if the policy says messages are not tracked.

## After going live on the custom domain

Walk through the site served from mabelrincon.pro in a clean window with the developer tools open: the home page without interacting, then every page in the menu. Under Application, note cookies and storage; under Network, every domain anything is loaded from. What you see must match the privacy policy and decision 3 in `docs/reversible-decisions.md`.

## Before the first email is sent

SPF, DKIM and DMARC set up on `mabelrincon.pro` if the sender uses that domain. Without them, form notifications end up in spam or never arrive.
