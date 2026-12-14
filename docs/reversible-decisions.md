# Reversible decisions and their triggers

This list records decisions made knowing they may change, each with the specific event that would force a review written down in advance. They are reviewed when the trigger fires, not before and not on a hunch.

Each entry has a status: **agreed** if it has been decided, **proposed** if it still needs confirming. A proposal is not applied until it becomes agreed in a `docs/` pull request.

## 1. Hosting

**Status.** Agreed.

**Current decision.** Cloudflare Workers with static assets, and server functions in the same Worker when they are needed.

**Why.** It brings DNS, CDN, certificate, hosting and server functions together under one provider, with a free plan that covers a portfolio, and it is the route the Astro documentation officially supports.

**What it does not give.** EU-only processing. International transfers rely on the EU-US Data Privacy Framework, with the standard contractual clauses of the data processing agreement as a fallback safeguard, and the privacy policy has to say so.

**Portability conditions (proposed).** While they hold, switching providers means changing the Astro adapter, the provider's configuration file and the DNS. If any of them is broken, it stops being a migration and becomes a rewrite.

- The Worker only serves static assets and runs API routes.
- API routes keep no state on Cloudflare: no KV, D1, R2, Durable Objects or queues.
- The code uses no Workers-only APIs outside the layer that isolates them in `src/lib`.

**Trigger.** The free plan no longer covers the site, Cloudflare changes its terms in a way that affects the privacy policy, or the site needs something that would break a portability condition.

**What gets evaluated then.** A European provider for static sites with functions, such as Bunny.net (Slovenia) or Scaleway (France).

## 2. Islands architecture

**Status.** Agreed.

**Current decision.** Astro generates as static HTML everything that needs no interaction: header and navigation, Home, the Amstrad image, the ITSM, web development and AI blocks, About, the footer, and text, links and images in general. Only interactive components ship client-side JavaScript, and the first one is the Contact form (`ContactForm.astro`), with client-side validation, a sending state and a success or error message.

The interaction is written as a plain `<script>` inside the `.astro` component, with no component framework. Astro processes and bundles that script and only loads it on the pages that use the component. Strictly speaking it is not an Astro island, because the `client:*` directives are for framework components, but it achieves the same thing: JavaScript is limited to the piece that needs it.

**Why.** A portfolio is mostly content. Without client-side JavaScript, pages load faster, work without scripts and have less surface for failure. For a form, a framework would add its runtime, an integration and one more dependency without doing anything a script cannot.

**What it brings with it.**

- The form works without JavaScript: it is a regular `<form method="post" action="/api/contact">`, and the script enhances it. The endpoint accepts form data and, when the request does not come from the script, responds with a redirect to the success or error page.
- Real validation and spam protection happen in the endpoint. Client-side validation helps whoever is typing; it does not protect anything.
- Pages are prerendered and only `src/pages/api/contact.ts` runs on demand, with `export const prerender = false`.
- Small future interactions follow the same route: a mobile menu with `<details>` or a short script, a carousel with CSS. A theme switcher needs an inline script in the `<head>` that runs before the first paint, so the page does not show up in the wrong theme first.

**Review trigger.** An interactive feature that spans several pages, shares state between components or has enough UI logic that a hand-written script becomes hard to maintain; the AI demo is the likely candidate. Svelte then comes in with `@astrojs/svelte`, only for that part and not for the whole site, and this entry is updated.

## 3. No cookie banner

**Status.** Proposed.

**Proposed decision.** The site shows no cookie banner. If the site uses any cookie at all, they are all technical or strictly necessary, and the privacy policy, or a separate cookie policy if one is needed, explains which ones and why there is no banner.

**Why.** The cookie guidance from the Spanish Data Protection Agency (AEPD) exempts technical and strictly necessary cookies from consent. A banner with a single accept button and nothing to reject is a pattern the same guidance calls misleading.

**Conditions.** The decision falls as soon as any of them breaks. If that happens, the banner goes in before the change is deployed.

- No analytics tool that sets cookies or persistent identifiers.
- No third-party embeds: no Google Fonts, videos, maps, pixels, social media buttons or messaging widgets. Fonts are served from the site itself.
- Links to LinkedIn and GitHub are plain links, with no widget or script.
- The contact form embeds no third-party scripts: it calls the site's own API route, and the server talks to the email service.
- If third-party spam protection such as Turnstile is wanted, what it stores on the device is checked first and this decision is reviewed.

**Review trigger.** Besides a broken condition, the AEPD changing its position on exempt cookies.

## 4. Code scanning with CodeQL

**Status.** Proposed.

**Proposed decision.** Off while the site is static and takes no user input. It is turned on in advanced mode, with its own workflow in `.github/workflows/codeql.yml` and actions pinned by SHA, in a pull request before the one that adds the first API route, so the analysis is already on `main` when that route lands.

**Why.** On a static site with no input it adds nothing but noise in the list of checks. With a route that receives form data, it does. In advanced mode the configuration lives in the repository, where it can be reviewed; in default mode it lives in the settings panel. If default mode were on, GitHub would reject the workflow's analyses.

**Trigger.** The pull request for the contact form endpoint.

**Review trigger, once active.** The site stops taking external input, or false positives force the queries to be tuned.
