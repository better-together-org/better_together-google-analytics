# Page views under Turbo

Community Engine navigates with Turbo, so most visits never reload the page. This gem sends one
`page_view` per visit from `turbo:load` (`VisitScript`), after checking the page's
`bt-third-party-tracking` meta tag, and sets `ga-disable-<id>` while a visit is in flight so a
private destination is never reported.

## Required property setting

Google's "page changes based on browser history events" enhanced measurement listens to
`pushState`, which Turbo calls on every visit, and sends its own `page_view` about a second later
(after this gem has switched measurement back on). Without the setting off, every Turbo visit is
counted twice, the second copy carrying the previous page as referrer. `send_page_view: false` does
not stop it; only the data stream setting does.

Turn it off for each stream that serves a Turbo site: Admin, Data streams, the web stream,
Enhanced measurement, Page views, Advanced settings, clear "Page changes based on browser history
events". It can also be set through the Admin API (`pageChangesEnabled: false`).

## What counts as a view

| Event | Counted |
|-------|---------|
| First load, link click, form redirect, back or forward (Turbo) | one `page_view` |
| Anchor-only change on the same page | no |
| Link prefetched on hover but not clicked | no (the page's scripts do not run) |
| Turbo frame navigation without `data-turbo-action="advance"` | no (URL does not change) |
| Turbo stream updates | no |
| Visit cancelled by another `turbo:before-visit` listener | no, and measurement stays on |
| First view while consent is denied, then the visitor accepts | sent again once consent is granted |

## Checking it

Load the site in a browser with the collect endpoint stubbed, click through several pages and
confirm one `page_view` per URL.
