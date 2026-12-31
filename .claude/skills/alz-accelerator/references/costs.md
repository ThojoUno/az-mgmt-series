# Costs

US list prices for East US 2 in USD, from the Azure Retail Prices API on December 30, 2026. A month is 730 hours. Prices vary by region, agreement and date, so look them up again before giving someone a figure.

## Default hub network

The v2.6.0 starter file turns this on in two regions:

| Item | Count | Per hour each | Per month |
|---|---|---|---|
| DDoS Network Protection plan | 1 | $4.03 | $2,944 |
| Azure Firewall Standard | 2 | $1.25 | $1,825 |
| ExpressRoute gateway, ErGw1AZ | 2 | $0.361 | $527 |
| Bastion Standard | 2 | $0.29 | $423 |
| VPN gateway, VpnGw1AZ | 2 | $0.21 | $307 |
| **Total** | | | **about $6,026** |

Not included: data processing and transfer, public IPs, DNS private resolver endpoints ($180 each a month), VPN connections and the ExpressRoute circuit, which is often a separate bill.

Each item is a separate decision. With `network_type: "none"` none of them is created. If a hub is needed, start with one region and only the parts someone has asked for. `Enable-DDoS-VNET` must be left out if there's no DDoS plan.

## Without a hub

- **Free or close to it:** management groups, policy assignments, role assignments, managed identities.
- **Logs:** $2.76 per GB ingested into analytics logs. A 2 GB daily cap limits that to about $168 a month. A cap also stops most collection until the next day, so choose it on purpose.
- **Defender for Cloud:** plans are charged per resource. Check what `Deploy-MDFC-Config-H224` enables before deploying it.
- **VM backup:** charged per protected VM plus storage, if `Deploy-VM-Backup` is assigned.
- **Self-hosted pipeline agents:** containers, a registry and possibly private networking.

## Look up a price

This is a public API and needs no sign-in. Service names are case-sensitive: DDoS is listed as `Azure DDOS Protection`.

```bash
curl -sG https://prices.azure.com/api/retail/prices --data-urlencode "\$filter=armRegionName eq 'eastus2' and serviceName eq 'Azure Firewall' and priceType eq 'Consumption'"
```

Show the quantity, rate and monthly figure for each item, give the region and date, and list what's left out.
