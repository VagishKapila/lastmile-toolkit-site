#!/bin/bash
# Verifies all critical URLs in the site before pushing.
# Run: bash scripts/verify-links.sh
# Fails fast on first broken link.

set -e

SITE="index.html"
ERRORS=0

echo "🔍 Verifying all package URLs..."

# All 9 packages — npm + github
URLS=(
  "https://www.npmjs.com/package/@varshylinc/auth-social"
  "https://www.npmjs.com/package/@varshylinc/mobile-payments"
  "https://www.npmjs.com/package/@varshylinc/onboarding-consent-engine"
  "https://www.npmjs.com/package/@varshylinc/team-management"
  "https://www.npmjs.com/package/@varshylinc/capacitor-build-verify"
  "https://www.npmjs.com/package/@varshylinc/notifications"
  "https://www.npmjs.com/package/@varshylinc/soren-screen"
  "https://www.npmjs.com/package/@varshylinc/cloud-storage-picker"
  "https://www.npmjs.com/package/@varshylinc/ui-inputs"
  "https://registry.npmjs.org/@varshylinc/auth-social"
  "https://registry.npmjs.org/@varshylinc/mobile-payments"
  "https://registry.npmjs.org/@varshylinc/notifications"
  "https://registry.npmjs.org/@varshylinc/soren-screen"
  "https://registry.npmjs.org/@varshylinc/cloud-storage-picker"
  "https://registry.npmjs.org/@varshylinc/ui-inputs"
  "https://github.com/VagishKapila/varshyl-toolkit"
  "https://vagishkapila.github.io/lastmile-toolkit-site/"
  "https://toolkit-demo-host-production.up.railway.app/health"
  "https://vagishkapila.com"
)

for URL in "${URLS[@]}"; do
  STATUS=$(curl -s -o /dev/null -w "%{http_code}" \
    --max-time 10 -L "$URL" 2>/dev/null)
  if [[ "$STATUS" == "200" || "$STATUS" == "301" || "$STATUS" == "302" ]]; then
    echo "  ✅ $STATUS — $URL"
  elif [[ "$URL" == https://www.npmjs.com/package/* ]]; then
    REGISTRY_URL="${URL/https:\/\/www.npmjs.com\/package\//https://registry.npmjs.org/}"
    REG_STATUS=$(curl -s -o /dev/null -w "%{http_code}" \
      --max-time 10 "$REGISTRY_URL" 2>/dev/null)
    if [[ "$REG_STATUS" == "200" ]]; then
      echo "  ✅ $REG_STATUS (registry) — $URL"
    else
      echo "  ❌ $STATUS — $URL"
      ERRORS=$((ERRORS + 1))
    fi
  else
    echo "  ❌ $STATUS — $URL"
    ERRORS=$((ERRORS + 1))
  fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Also check index.html for old broken patterns
echo "🔍 Checking index.html for bad URL patterns..."

# Should not contain npmjs.com without www
if grep -q "https://npmjs.com/package/" "$SITE"; then
  echo "  ❌ Found https://npmjs.com without www — use https://www.npmjs.com"
  ERRORS=$((ERRORS + 1))
else
  echo "  ✅ No bare npmjs.com URLs found"
fi

# Should not have broken placeholder hrefs
BROKEN_HREFS=$(grep -c 'href="https://#"' "$SITE" || true)
if [[ "$BROKEN_HREFS" -gt "0" ]]; then
  echo "  ❌ Found $BROKEN_HREFS broken href=https://#"
  ERRORS=$((ERRORS + 1))
else
  echo "  ✅ No malformed hrefs found"
fi

echo ""
if [[ "$ERRORS" -eq "0" ]]; then
  echo "✅ All links verified. Safe to push."
  exit 0
else
  echo "❌ $ERRORS issue(s) found. Fix before pushing."
  exit 1
fi
