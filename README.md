# Stadium Seat Tokenization Smart Contract

A robust Clarity smart contract for tokenizing stadium seats as NFTs on the Stacks blockchain. This contract implements the SIP-009 NFT standard with built-in marketplace functionality and comprehensive event management.

## Features

### 🎫 NFT Tokenization
- **SIP-009 Compliant**: Full implementation of the Stacks NFT standard
- **Unique Seat Metadata**: Each token contains section, row, seat number, event ID, and tier information
- **Batch Minting**: Mint up to 50 seats in a single transaction
- **Custom Token URIs**: Set individual metadata URIs for each seat

### 🏟️ Event Management
- Create and manage stadium events with name, date, and venue
- Toggle event status (active/inactive)
- Link seats to specific events
- Query event details

### 💰 Built-in Marketplace
- **List Seats**: Token holders can list their seats for sale
- **Buy/Sell**: Direct peer-to-peer transactions
- **Royalty System**: Configurable royalty percentage (default 5%) paid to contract owner
- **Automatic Transfers**: Seamless ownership transfer on purchase

### 🔒 Security Features
- Owner-only administrative functions
- Principal validation (prevents invalid recipients)
- Transfer authorization checks
- Duplicate token prevention
- Input validation for all parameters

## Contract Architecture

### Data Structures

```clarity
token-owners: uint -> principal
token-metadata: uint -> {section, row, seat-number, event-id, tier}
events: uint -> {name, date, venue, active}
listings: uint -> {price, seller, for-sale}
operator-approvals: {owner, operator} -> bool
```

## Core Functions

### Minting Functions

#### `mint-seat`
Mint a single stadium seat NFT (owner only).

```clarity
(mint-seat 
  "A"        ;; section
  u10        ;; row
  u5         ;; seat-number
  u1         ;; event-id
  "VIP"      ;; tier
  'SP123...  ;; recipient
)
```

#### `batch-mint`
Mint multiple seats in one transaction (up to 50 seats).

```clarity
(batch-mint (list
  {section: "A", row: u1, seat: u1, event-id: u1, tier: "Premium", recipient: 'SP123...}
  {section: "A", row: u1, seat: u2, event-id: u1, tier: "Premium", recipient: 'SP456...}
))
```

### Event Management

#### `create-event`
Create a new stadium event (owner only).

```clarity
(create-event 
  u1                    ;; event-id
  u"Champions League"   ;; name
  u1735689600          ;; date (unix timestamp)
  u"Stadium Arena"      ;; venue
)
```

#### `toggle-event-status`
Activate or deactivate an event (owner only).

```clarity
(toggle-event-status u1)
```

### Marketplace Functions

#### `list-seat`
List a seat for sale at a specified price.

```clarity
(list-seat u1 u1000000) ;; token-id, price in microstacks
```

#### `unlist-seat`
Remove a seat from the marketplace.

```clarity
(unlist-seat u1)
```

#### `buy-seat`
Purchase a listed seat. Automatically transfers STX and updates ownership.

```clarity
(buy-seat u1) ;; token-id
```

### Transfer Functions

#### `transfer`
Transfer a seat NFT to another address (SIP-009 standard).

```clarity
(transfer u1 tx-sender 'SP123...) ;; token-id, sender, recipient
```

### Query Functions

#### `get-seat-metadata`
Retrieve complete seat information.

```clarity
(get-seat-metadata u1)
;; Returns: {section: "A", row: u10, seat-number: u5, event-id: u1, tier: "VIP"}
```

#### `get-listing`
Get marketplace listing details.

```clarity
(get-listing u1)
;; Returns: {price: u1000000, seller: 'SP123..., for-sale: true}
```

#### `get-event`
Get event information.

```clarity
(get-event u1)
;; Returns: {name: u"Champions League", date: u1735689600, venue: u"Stadium Arena", active: true}
```

#### `get-balance`
Get the number of seats owned by an address.

```clarity
(get-balance 'SP123...)
;; Returns: (ok u5)
```

#### `get-owner`
Get the owner of a specific token.

```clarity
(get-owner u1)
;; Returns: (ok (some 'SP123...))
```

### Admin Functions

#### `set-contract-uri`
Update the base URI for contract metadata (owner only).

```clarity
(set-contract-uri u"https://new-metadata-url.com/")
```

#### `set-token-uri`
Set individual token URI (owner only).

```clarity
(set-token-uri u1 u"https://metadata.com/token/1")
```

#### `set-royalty-percent`
Update marketplace royalty percentage (owner only, max 100%).

```clarity
(set-royalty-percent u10) ;; 10% royalty
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner |
| u101 | err-not-token-owner | Caller doesn't own the token |
| u102 | err-token-exists | Token ID already exists |
| u103 | err-token-not-found | Token doesn't exist |
| u104 | err-listing-not-found | No marketplace listing found |
| u105 | err-insufficient-funds | Insufficient STX balance |
| u106 | err-transfer-failed | Transfer operation failed |
| u107 | err-not-for-sale | Seat is not listed for sale |
| u108 | err-invalid-price | Invalid price value |
| u109 | err-seat-occupied | Seat already occupied |
| u110 | err-event-not-found | Event doesn't exist |
| u111 | err-unauthorized | Unauthorized action |
| u112 | err-invalid-recipient | Invalid recipient principal |
| u113 | err-invalid-input | Invalid input parameter |

## Deployment

1. **Deploy the contract** to Stacks blockchain using Clarinet or Stacks CLI
2. **Initialize events** using `create-event`
3. **Mint seats** for the events using `mint-seat` or `batch-mint`
4. **Users can list and trade** seats on the built-in marketplace

## Testing

```bash
# Run tests with Clarinet
clarinet test

# Check contract
clarinet check

# Deploy to testnet
clarinet deploy --testnet
```

## Use Cases

- **Concert Venues**: Tokenize concert seats with resale marketplace
- **Sports Stadiums**: Season tickets as transferable NFTs
- **Theater Events**: Secure ticket distribution with royalties
- **Conference Halls**: Event seating with tier-based pricing
- **Virtual Events**: Digital seat allocation with metadata
