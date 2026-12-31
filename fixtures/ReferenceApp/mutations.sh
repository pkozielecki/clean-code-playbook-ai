#!/usr/bin/env bash
# Breaks the main rules one by one, and checks that a test fails each time (skill `prove`).
# Run it from this folder: ./mutations.sh
# shellcheck disable=SC2016 # the $0 and $1 below are Swift, not shell
set -uo pipefail

check=../../skills/prove/scripts/mutation-check.sh
read -ra test_command <<< "${TEST_COMMAND:-swift test}"
count=0
failures=0

if [[ ! -x "$check" ]]; then
    echo "Run this from fixtures/ReferenceApp, inside the kit: $check is missing." >&2
    exit 2
fi

rule() { # rule FILE 'text' 'replacement'
    echo "== $1: '$2' -> '$3'"
    "$check" "$1" "$2" "$3" -- "${test_command[@]}" | grep -E "CAUGHT|COULD NOT|Test [a-zA-Z_]+\(.* failed after"
    [[ "${PIPESTATUS[0]}" -eq 0 ]] || failures=$((failures + 1))
    count=$((count + 1))
}

# The total
rule Sources/Core/Basket.swift 'price * Decimal(quantity)' 'price'
rule Sources/Core/Basket.swift '$0 + $1.lineTotal' '$1.lineTotal'

# Loyalty points
rule Sources/Loyalty/LoyaltyPoints.swift 'total / 10' 'total / 11'
rule Sources/Loyalty/LoyaltyPoints.swift '.down)' '.up)'
rule Sources/Loyalty/LoyaltyPoints.swift 'guard total > 0' 'guard total != 0'

# What the server says
rule Sources/BasketAPI/RemoteBasketLoader.swift '200 ..< 300 ~= status' '200 ..< 600 ~= status'
rule Sources/BasketAPI/RemoteBasketLoader.swift 'if Task.isCancelled' 'if false'
rule Sources/BasketAPI/RemoteBasketLoader.swift '.reloadIgnoringLocalCacheData' '.useProtocolCachePolicy'
rule Sources/BasketAPI/RemoteBasketLoader.swift '.networkConnectionLost, .timedOut,' '.networkConnectionLost,'
rule Sources/BasketAPI/RemoteBasketLoader.swift '        report(error)' ''
rule Sources/BasketAPI/BasketResponse.swift 'currencyCode: currency' 'currencyCode: "EUR"'

# The saved basket
rule Sources/BasketStorage/OfflineBasketLoader.swift 'catch BasketLoadError.offline' 'catch is BasketLoadError'
rule Sources/BasketStorage/OfflineBasketLoader.swift '            save(loaded.basket)' ''
rule Sources/BasketStorage/OfflineBasketLoader.swift 'withIntermediateDirectories: true' 'withIntermediateDirectories: false'
rule Sources/BasketStorage/OfflineBasketLoader.swift '.saved(saved.savedAt)' '.saved(now())'
rule Sources/BasketStorage/OfflineBasketLoader.swift 'report(error) // The shopper' '// The shopper'
rule Sources/BasketStorage/OfflineBasketLoader.swift 'catch CocoaError.fileReadNoSuchFile' 'catch CocoaError.fileReadTooLarge'

# What the shopper sees
rule Sources/Checkout/CheckoutViewModel.swift '            guard !Task.isCancelled else { return }
            self.loaded' '            self.loaded'
rule Sources/Checkout/CheckoutViewModel.swift '            guard !Task.isCancelled else { return }
            failure = error' '            failure = error'
rule Sources/Checkout/CheckoutViewModel.swift '?? .unavailable' '?? nil'
rule Sources/Checkout/CheckoutViewModel.swift 'if let failure, !isLoading' 'if let failure'
rule Sources/Checkout/CheckoutViewModel.swift 'return .refreshFailed(savedAt: date)' 'return .refreshFailed(savedAt: nil)'
rule Sources/Checkout/CheckoutViewModel.swift '            failure = nil' ''
rule Sources/Checkout/CheckoutViewModel.swift 'self.loaded = loaded' 'self.loaded = self.loaded ?? loaded'
rule Sources/Checkout/CheckoutTexts.swift 'offline. This is your basket from \(Self.format(savedAt))' 'offline'
rule Sources/Checkout/CheckoutTexts.swift 'refresh. This is your basket from \(Self.format(savedAt))' 'refresh'
rule Sources/Checkout/CheckoutViewModel.swift 'loadRequest += 1' 'loadRequest += 0'

rule Sources/Checkout/CheckoutViewModel.swift '        for await _ in loadEnd {}' ''
rule Sources/Checkout/CheckoutViewModel.swift '        pull?.finish()' ''

# Where the app connects
rule Sources/ShopApp/ShopConfiguration.swift '["http", "https"].contains(scheme)' '!scheme.isEmpty'
rule Sources/ShopApp/ShopConfiguration.swift 'url.host()?.isEmpty == false' 'url.host() != nil'
rule Sources/ShopApp/AppFlow.swift 'case .closed: sheet = nil' 'case .closed: break'

echo
if [[ "$failures" -gt 0 ]]; then
    echo "$failures of $count weren't caught, or couldn't run."
    exit 1
fi
echo "All $count were caught."
