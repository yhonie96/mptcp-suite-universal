# MPTCP Suite Universal

OpenWrt LuCI and backend tooling for direct multi-WAN failover, destination-based IPv4 traffic policies, and optional Multipath TCP (MPTCP) bonding through Xray.

## Operating modes

- **Paused / Direct:** The `/etc/mptcp-suite/paused` marker indicates that the suite is paused. Direct routing and failover do not require a remote MPTCP server. Kernel MPTCP support does not mean the tunnel is active.
- **Active MPTCP:** The suite allocates routing resources, configures MPTCP endpoints, and uses Xray profiles and TPROXY to divert selected traffic. Active bonding requires a reachable, compatible MPTCP-enabled server and Xray endpoint. Keep the suite paused if the server is unavailable.

### Traffic policy and failover in Paused / Direct mode

Enabled `wwan` rules match LAN traffic by destination IPv4 address or range, including destinations populated from configured domains via the router's DNS policy. Matching traffic uses the `wwan` policy (default mark `0x102`, table `101`). Unmatched traffic follows system routing, typically the primary WAN. These rules match destinations, not individual client identities.

When the primary WAN fails, the monitor can switch the main default route to the healthy secondary WAN. When `wwan` fails, marked traffic can move to the healthy primary WAN. When service returns, the monitor attempts to restore the original split without rewriting the manual traffic policy.

Routing package release `0.1-r2` prefers `ip-full` for paused failover. The monitor can probe the primary WAN from its source address after checking the expected interface and gateway. When both WAN defaults are present in the policy table, it checks the effective marked route instead of treating the presence of the `wwan` route as proof of recovery.

Field checks on OpenWrt 25.12.5 x86/64 verified route selection and restoration during primary-WAN internet loss with carrier up and during a secondary interface down/up cycle. Secondary-WAN internet loss with the Wi-Fi link still up was not verified. Route lookups do not prove client connectivity. Verify new client connections separately; existing sessions may drop when the egress WAN changes.

## Packages

- `mptcp-suite-core`: UCI state, WAN and gateway detection, resource allocation, and MPTCP limits.
- `mptcp-suite-routing`: Routing transactions, rollback, and the paused-mode failover monitor.
- `mptcp-suite-traffic`: Destination-based IPv4 policy generation, nftables classification, and LuCI policy management.
- `mptcp-suite-dual-xray`: Secondary rate-limited Xray service, Xray DNS service, geodata updater, and RPC handlers.
- `luci-app-mptcp-suite`: LuCI interface, activation and direct restore, endpoint daemon, Xray profiles, and backup/restore RPCs.

## Prerequisites

- **Router OS:** OpenWrt 25.12.x with `apk` and `nftables`. The GitHub Actions APK build targets x86/64 using the OpenWrt 25.12.5 SDK. Use packages appropriate for your target.
- **Direct failover:** Configure two WANs with usable gateways and metrics, and enable paused-mode failover. The routing package depends on `ip-full`.
- **Active bonding only:** MPTCP-capable router kernel and tooling, plus a reachable MPTCP-enabled server with compatible Xray VLESS/Reality settings.

## APK installation and upgrades

### Fresh installation

Download `mptcp-suite-apks-x86_64` from a successful **Build OpenWrt APK** run for the intended commit. Extract and verify the artifact, then transfer the five suite APKs to an otherwise empty `/tmp/mptcp-apk/` on the router. From a LAN session or local console, install only APKs from a build you trust:

```sh
apk add --allow-untrusted /tmp/mptcp-apk/*.apk
```

`--allow-untrusted` permits installation of APKs that are not signed by a trusted package key. Use it only for artifacts you have verified and trust.

### Upgrade an existing installation

For the paused failover fix alone, select the `mptcp-suite-routing` APK at release `0.1-r2` from the successful build that contains the fix. Do not reinstall all five packages just to update routing. Back up UCI settings and local Xray/DNS configuration, keep a rollback copy, and use a LAN session or local console. Upgrades can overwrite manually patched scripts and affect running services. Check the configuration after installation rather than assuming every local file was preserved.

Keep the suite paused during the upgrade. After installation, verify the paused marker and monitor, then check the normal default route and the route for marked traffic. Do not activate MPTCP to verify a routing-only update.

## First-time setup

1. In **LuCI > MPTCP Suite**, detect and verify the primary and secondary WANs and gateways.
2. In **Traffic Policy**, configure IPv4 destinations or domains that should use `wwan`.
3. Verify new LAN client connections and check failover and recovery in Paused / Direct mode before relying on it.
4. Configure Xray server profiles only if you intend to use Active MPTCP. Validate server availability before activation.

## Language and tests

LuCI labels use Indonesian. Source identifiers, RPC contracts, tests, and technical documentation use US English.

Run the full test suite through GitHub Actions or in an isolated development environment, not on a production router. Use mocks for routing and service operations. A passing mock test does not replace a controlled LAN-side connectivity test.
