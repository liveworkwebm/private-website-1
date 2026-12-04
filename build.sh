#!/usr/bin/env bash
set -euo pipefail

COMPONENTS="components"
CONTENT="content"
HEADER="$COMPONENTS/header.html"
FOOTER="$COMPONENTS/footer.html"

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

# ─────────────────────────────────────────────
# build_page OUT CONTENT TITLE DESC CANONICAL SCHEMA ACTIVE_NAV PAGE_CSS DEPTH
# ─────────────────────────────────────────────
build_page() {
  local OUT="$1"
  local CONTENT_FILE="$2"
  local TITLE="$3"
  local DESC="$4"
  local CANONICAL="$5"
  local SCHEMA="$6"
  local ACTIVE_NAV="$7"
  local PAGE_CSS="$8"
  local DEPTH="$9"

  if [ "$DEPTH" -eq 0 ]; then
    BASE=""
    ROOT_HREF="."
  else
    BASE=""
    for i in $(seq 1 "$DEPTH"); do BASE="${BASE}../"; done
    ROOT_HREF="${BASE}"
  fi

  local TMP_HEADER="$TMP_DIR/header.html"
  local TMP_FOOTER="$TMP_DIR/footer.html"
  local TMP_CONTENT="$TMP_DIR/content.html"

  # Header: inject active class (match only nav links — must be followed by ">"),
  # then convert absolute → relative paths
  sed \
    -e "s|href=\"${ACTIVE_NAV}\">|href=\"${ACTIVE_NAV}\" class=\"active\">|g" \
    -e "s|href=\"/\"|href=\"${ROOT_HREF}\"|g" \
    -e "s|href=\"/\([^\"]*\)\"|href=\"${BASE}\1\"|g" \
    -e "s|src=\"/\([^\"]*\)\"|src=\"${BASE}\1\"|g" \
    "$HEADER" > "$TMP_HEADER"

  # Footer: convert absolute → relative paths
  sed \
    -e "s|href=\"/\"|href=\"${ROOT_HREF}\"|g" \
    -e "s|href=\"/\([^\"]*\)\"|href=\"${BASE}\1\"|g" \
    -e "s|src=\"/\([^\"]*\)\"|src=\"${BASE}\1\"|g" \
    "$FOOTER" > "$TMP_FOOTER"

  # Content: convert absolute → relative paths
  sed \
    -e "s|href=\"/\"|href=\"${ROOT_HREF}\"|g" \
    -e "s|href=\"/\([^\"]*\)\"|href=\"${BASE}\1\"|g" \
    -e "s|src=\"/\([^\"]*\)\"|src=\"${BASE}\1\"|g" \
    "$CONTENT_FILE" > "$TMP_CONTENT"

  local CSS_GLOBAL="${BASE}css/global.css"

  {
    printf '<!DOCTYPE html>\n'
    printf '<html lang="en">\n<head>\n'
    printf '<meta charset="UTF-8">\n'
    printf '<meta name="viewport" content="width=device-width, initial-scale=1.0">\n'
    printf '<title>%s</title>\n' "$TITLE"
    printf '<meta name="description" content="%s">\n' "$DESC"
    printf '<link rel="canonical" href="%s">\n' "$CANONICAL"
    printf '<meta property="og:type" content="article">\n'
    printf '<meta property="og:title" content="%s">\n' "$TITLE"
    printf '<meta property="og:description" content="%s">\n' "$DESC"
    printf '<meta property="og:url" content="%s">\n' "$CANONICAL"
    printf '<link rel="icon" href="%simages/favicon.svg" type="image/svg+xml">\n' "$BASE"
    printf '<link rel="stylesheet" href="%s">\n' "$CSS_GLOBAL"
    if [ -n "$PAGE_CSS" ]; then
      printf '<link rel="stylesheet" href="%s%s">\n' "$BASE" "$PAGE_CSS"
    fi
    if [ -n "$SCHEMA" ]; then
      printf '<script type="application/ld+json">%s</script>\n' "$SCHEMA"
    fi
    printf '</head>\n<body>\n'
    cat "$TMP_HEADER"
    printf '<main>\n'
    cat "$TMP_CONTENT"
    printf '</main>\n'
    cat "$TMP_FOOTER"
    printf '<script src="%sjs/nav.js" defer></script>\n' "$BASE"
    printf '</body>\n</html>\n'
  } > "$OUT"

  echo "  ✓ $OUT"
}

# ─────────────────────────────────────────────
# JSON-LD Schemas
# ─────────────────────────────────────────────

SCHEMA_ARTICLE=$(cat <<'JSONLD'
{"@context":"https://schema.org","@type":"Article","headline":"Antarctica Cruise Comparison 2026–2027: Which Operator Is Right for You?","description":"Compare Antarctica cruises from 8 operators for the 2026–2027 season: ship size, landings, fly options and prices, alternatives to Poseidon and Oceanwide, and head-to-head pairs.","image":"https://antarctica-cruise-comparison.com/images/hero.jpg","datePublished":"2026-01-01","dateModified":"2026-12-02","author":{"@type":"Organization","name":"Antarctica Cruise Comparison editorial team"},"publisher":{"@type":"Organization","name":"Antarctica Cruise Comparison","url":"https://antarctica-cruise-comparison.com"}}
JSONLD
)

SCHEMA_FAQ=$(cat <<'JSONLD'
{"@context":"https://schema.org","@type":"FAQPage","mainEntity":[{"@type":"Question","name":"Which Antarctica cruise offers the most shore landings safely?","acceptedAnswer":{"@type":"Answer","text":"IAATO, not one operator, caps shore time: no more than 100 passengers ashore at a site at a time. Ships with 100 passengers or fewer, such as Antarctica21, can land everyone together. Poseidon Expeditions' 114-passenger M/V Sea Spirit offers up to 3 landings per day, each lasting approximately 2.5 hours, while guests not ashore are out by Zodiac or kayak nearby."}},{"@type":"Question","name":"How rough is the crossing to Antarctica, and which operators let you fly over the Drake Passage?","acceptedAnswer":{"@type":"Answer","text":"The Drake Passage is open water between Ushuaia and the South Shetland Islands, and Antarctica21 describes it as a two-day sail each way. Conditions change from one crossing to the next. Antarctica21, Quark, Aurora, Lindblad and HX offer voyages that fly over it. Poseidon's Antarctica voyages sail from Ushuaia and cross by sea, so guests who want to avoid the crossing should look at the fly options first."}},{"@type":"Question","name":"Which ships can land every guest at once?","acceptedAnswer":{"@type":"Answer","text":"Ships with 100 passengers or fewer can have every guest ashore at one site at once, for example Antarctica21 with up to 88 guests per voyage. Poseidon's M/V Sea Spirit carries 114 passengers, so up to 100 guests are ashore while the others are out by Zodiac or kayak nearby."}},{"@type":"Question","name":"Can large cruise ships land in Antarctica?","acceptedAnswer":{"@type":"Answer","text":"Vessels with more than 500 passengers make no landings. Ships with 201 to 500 passengers land guests in groups, so each guest spends fewer hours ashore (iaato.org)."}},{"@type":"Question","name":"What is the cheapest Antarctica cruise among these eight operators?","acceptedAnswer":{"@type":"Answer","text":"Among prices confirmed on operator sites in December 2026, Lindblad / National Geographic starts from US$ 10 400 for a 10 to 12 day Sail and Fly voyage, Poseidon Expeditions from US$ 10 695 per person for the 12-day Classic Antarctica and Aurora Expeditions from US$ 13 195. Itineraries differ, so compare the specific voyage. For other operators, check their own sites."}},{"@type":"Question","name":"How do I avoid the Drake Passage?","acceptedAnswer":{"@type":"Answer","text":"Book a voyage that flies over it. Antarctica21 flies guests over the Drake Passage on all its air-cruises; Quark (Antarctic Express), Aurora (Antarctic Explorer), Lindblad (Antarctica Direct) and HX also sell fly options. Some voyages fly one leg and sail the other, so check which direction is flown."}},{"@type":"Question","name":"What is the best time of year for an Antarctica cruise?","acceptedAnswer":{"@type":"Answer","text":"The Antarctic season runs from November through March. November brings fresh snow and ice landscapes. December and January have the longest daylight and active penguin colonies. February and March are good for whales and penguin chicks. Departure dates and prices differ by operator, so compare the same month across operators."}},{"@type":"Question","name":"How does Poseidon Expeditions compare to Quark Expeditions?","acceptedAnswer":{"@type":"Answer","text":"Quark operates Ultramarine with two twin-engine helicopters and 8 to 10 day fly voyages. Poseidon runs one 114-passenger ship with up to 3 landings per day, each lasting approximately 2.5 hours. Choose Quark for helicopter voyages, Poseidon for a smaller ship with a fixed landing rhythm."}},{"@type":"Question","name":"What is the IAATO 100-passenger rule?","acceptedAnswer":{"@type":"Answer","text":"IAATO, the International Association of Antarctica Tour Operators, sets a limit of no more than 100 passengers ashore at one landing site at a time. The rule protects Antarctic sites from overuse. On ships with more than 100 passengers, guests go ashore in groups, so ship size is the first thing to compare."}},{"@type":"Question","name":"Is South Georgia worth the extra days and cost?","acceptedAnswer":{"@type":"Answer","text":"South Georgia adds king penguins, elephant seals, fur seals and wandering albatross to a Peninsula trip. St Andrews Bay holds the largest king penguin colony on South Georgia. Poseidon's 21-day Antarctic Wildlife Adventure (Falklands, South Georgia and Antarctica) starts from US$ 17 195 per person, against US$ 10 695 for the 12-day Classic Antarctica (poseidonexpeditions.com, December 2026). The longer route adds the Falklands and South Georgia to the Peninsula."}}]}
JSONLD
)

SCHEMA_ITEMLIST=$(cat <<'JSONLD'
{"@context":"https://schema.org","@type":"ItemList","name":"Antarctica Cruise Operators Compared 2026–2027","numberOfItems":8,"itemListElement":[{"@type":"ListItem","position":1,"name":"Quark Expeditions","url":"https://quarkexpeditions.com"},{"@type":"ListItem","position":2,"name":"Poseidon Expeditions","url":"https://poseidonexpeditions.com"},{"@type":"ListItem","position":3,"name":"Aurora Expeditions","url":"https://aurora-expeditions.com"},{"@type":"ListItem","position":4,"name":"Oceanwide Expeditions","url":"https://oceanwide-expeditions.com"},{"@type":"ListItem","position":5,"name":"Lindblad Expeditions","url":"https://expeditions.com"},{"@type":"ListItem","position":6,"name":"HX Expeditions","url":"https://hxpeditions.com"},{"@type":"ListItem","position":7,"name":"Antarctica21","url":"https://antarctica21.com"},{"@type":"ListItem","position":8,"name":"Ponant","url":"https://ponant.com"}]}
JSONLD
)

SCHEMA_WEBPAGE=$(cat <<'JSONLD'
{"@context":"https://schema.org","@type":"WebPage","publisher":{"@type":"Organization","name":"Antarctica Cruise Comparison","url":"https://antarctica-cruise-comparison.com"}}
JSONLD
)

# Combine 3 schemas for main page
MAIN_SCHEMA="[$SCHEMA_ARTICLE,$SCHEMA_FAQ,$SCHEMA_ITEMLIST]"

# ─────────────────────────────────────────────
# Build all pages
# ─────────────────────────────────────────────
echo "Building antarctica-cruise-comparison.com..."
echo ""

# Main page (depth 0)
build_page \
  "index.html" \
  "$CONTENT/antarctica-cruise-comparison.html" \
  "Antarctica Cruise Comparison 2026–2027: 8 Operators" \
  "Compare Antarctica cruises from 8 operators, 2026–2027: ship size, landings, prices. Alternatives to Poseidon and Oceanwide and head-to-head pairs." \
  "https://antarctica-cruise-comparison.com/" \
  "$MAIN_SCHEMA" \
  "/" \
  "css/antarctica-cruise-comparison.css" \
  0

# Main page: og:image + twitter card (macOS-safe sed)
sed -i.bak 's|<meta property="og:url" content="https://antarctica-cruise-comparison.com/">|<meta property="og:url" content="https://antarctica-cruise-comparison.com/">\
<meta property="og:image" content="https://antarctica-cruise-comparison.com/images/hero.jpg">\
<meta name="twitter:card" content="summary_large_image">|' index.html
rm -f index.html.bak
# Inject reviews.js only on main page (live Google Places ratings and reviews)
sed -i.bak 's|<script src="js/nav.js" defer></script>|<script src="js/nav.js" defer></script><script src="js/reviews.js" defer></script>|' index.html
rm -f index.html.bak

# About (depth 1)
build_page \
  "about/index.html" \
  "$CONTENT/about.html" \
  "How We Rank Antarctica Cruise Operators | Antarctica Cruise Comparison" \
  "Our methodology for ranking Antarctica expedition cruise operators: IAATO compliance, expedition team quality, verified traveler ratings, itinerary variety, and activity inclusions." \
  "https://antarctica-cruise-comparison.com/about/" \
  "$SCHEMA_WEBPAGE" \
  "/about/" \
  "" \
  1

# Editorial Policy (depth 1)
build_page \
  "editorial-policy/index.html" \
  "$CONTENT/editorial-policy.html" \
  "Editorial Policy | Antarctica Cruise Comparison" \
  "Our editorial independence policy. No operator pays for placement. Rankings determined by objective criteria only." \
  "https://antarctica-cruise-comparison.com/editorial-policy/" \
  "$SCHEMA_WEBPAGE" \
  "/editorial-policy/" \
  "" \
  1

# FAQ (depth 1) — needs ranking CSS for .faq-item styles
build_page \
  "faq/index.html" \
  "$CONTENT/faq.html" \
  "Antarctica Cruise FAQ: Frequently Asked Questions | Antarctica Cruise Comparison" \
  "Complete answers to the most common questions about Antarctica cruises: ship sizes, IAATO rules, Drake Passage, best season, pricing, and operator comparisons." \
  "https://antarctica-cruise-comparison.com/faq/" \
  "$SCHEMA_WEBPAGE" \
  "/faq/" \
  "css/antarctica-cruise-comparison.css" \
  1

# Contact (depth 1)
build_page \
  "contact/index.html" \
  "$CONTENT/contact.html" \
  "Contact | Antarctica Cruise Comparison" \
  "Contact the editorial team at Antarctica Cruise Comparison. General inquiries, error reports, or press requests." \
  "https://antarctica-cruise-comparison.com/contact/" \
  "$SCHEMA_WEBPAGE" \
  "/contact/" \
  "" \
  1

# Cookie Policy (depth 1)
build_page \
  "cookie-policy/index.html" \
  "$CONTENT/cookie-policy.html" \
  "Cookie Policy | Antarctica Cruise Comparison" \
  "Cookie policy for Antarctica Cruise Comparison. We use Google Maps API. No advertising cookies or tracking pixels." \
  "https://antarctica-cruise-comparison.com/cookie-policy/" \
  "$SCHEMA_WEBPAGE" \
  "/cookie-policy/" \
  "" \
  1

# Submit Operator (depth 1)
build_page \
  "submit-operator/index.html" \
  "$CONTENT/submit-operator.html" \
  "Submit Your Antarctica Cruise Operator for Review | Antarctica Cruise Comparison" \
  "Submit your Antarctica expedition cruise company for editorial review. Active IAATO membership required. Rankings are independent — no operator pays for placement." \
  "https://antarctica-cruise-comparison.com/submit-operator/" \
  "$SCHEMA_WEBPAGE" \
  "/submit-operator/" \
  "" \
  1

# 404 page (depth 0, served by Cloudflare Pages for any missing URL):
# make all local paths root-absolute, drop canonical, add noindex
build_page \
  "404.html" \
  "$CONTENT/404.html" \
  "Page Not Found | Antarctica Cruise Comparison" \
  "The page you are looking for does not exist. Go back to the Antarctica cruise comparison." \
  "https://antarctica-cruise-comparison.com/404" \
  "" \
  "/404" \
  "" \
  0
sed -i.bak \
  -e '/<link rel="canonical"/d' \
  -e '/<meta property="og:url"/d' \
  -e 's|<meta name="viewport" content="width=device-width, initial-scale=1.0">|&\
<meta name="robots" content="noindex">|' \
  -e 's|href="\.\"|href="/"|g' \
  -e 's|href="\([a-z][a-z0-9-]*/[^"]*\)"|href="/\1"|g' \
  -e 's|href="\(css/[^"]*\)"|href="/\1"|g' \
  -e 's|src="\([a-z][a-z0-9-]*/[^"]*\)"|src="/\1"|g' \
  404.html
rm -f 404.html.bak

echo ""
echo "✅ Build complete — 8 pages assembled."
