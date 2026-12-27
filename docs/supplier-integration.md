# Supplier integration contract

Each supplier adapter should normalize supplier data into the internal `products`, `offers`,
`product_images` and `offer_vehicle_fitment` model.

Minimum incoming fields:
- supplier SKU and/or OEM number
- product name and category
- condition (new genuine / aftermarket / used genuine / refurbished)
- stock quantity and currency
- item price, shipping price, taxes/duties where known
- destination coverage
- estimated delivery date or delivery-days value
- return/warranty terms
- image URLs and fitment evidence

Rules:
1. Convert all customer-facing prices to SAR while retaining original currency and FX timestamp in the eventual finance ledger.
2. Reject or hide offers if delivery ETA is missing or greater than 14 days.
3. Do not claim guaranteed delivery unless the carrier/supplier contract supports it.
4. Re-check stock and ETA before checkout.
5. Never store raw API secrets in the database; use a secrets manager and store only a reference.
6. Require seller verification and retain audit logs for stock, price, ETA and order changes.

Suggested adapter interface:
`search(query)`, `getOffer(sku)`, `reserve(sku, quantity)`, `createShipment(order)`,
`trackShipment(trackingNumber)`, `cancel(order)`.

Saudi-only launch: seller onboarding must capture city, district, address, and map coordinates. Only verified sellers with country_code=SA are displayed in the customer-facing yard directory.

## In-app messaging
The API includes JWT-protected conversation endpoints. Only conversation participants can read or send messages. Before production, add OTP verification, rate limits, abuse reporting/blocking, attachment scanning, push notifications, moderation workflow, retention policy and privacy/legal review. The current Flutter page is an initial messaging entry screen; the complete chat UI and push notifications are not yet implemented.
