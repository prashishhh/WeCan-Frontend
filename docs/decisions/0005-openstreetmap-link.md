# 0005 — Allow the OpenStreetMap copyright page

Proposed on 2026-12-28 · Owner — frontend maintainers

## Context

Most places come from OpenStreetMap. Its licence asks for a visible credit that leads to its copyright page wherever the data is shown. `ExternalLinkOpener` opened only the two legal pages from the configuration.

## Decision

1. `www.openstreetmap.org` joins the allowed hosts. The address is a constant in `lib/core/links/external_link_opener.dart`, so nothing from a server or a person decides what opens.
2. The page opens in the phone's in-app browser sheet over HTTPS, like the legal pages. It shares no cookies with the app and gets no data from it.
3. "© OpenStreetMap contributors" stands on the page of every place whose data comes from there, and under the full lists of places once they are built. The home page has at most six places in a row and leaves it out: the owner wants that page free of small print, and each card opens a page with the credit.

## Tradeoffs

- The [attribution guidelines](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines) prefer a credit that is seen without a tap. If OpenStreetMap or a legal check asks for it, the credit returns under the row on the home page.
- One more host outside our control can be opened. It is reached only by tapping the credit.
- The credit of a place's photo leads to other hosts. That link belongs to the place page and needs its own decision there.
