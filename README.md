# GarageVault Smart Contract

A secure NFT vehicle storage and management platform built on the Stacks blockchain using Clarity.

## Overview

GarageVault is a smart contract that enables players to mint, store, manage, and transfer NFT vehicles in a secure digital garage. Each player can maintain an inventory of up to 50 vehicles with full tracking and ownership verification.

## Features

### 🚗 Vehicle Management
- **Mint Vehicles**: Create unique NFT vehicles with custom attributes
- **Transfer Vehicles**: Safely transfer vehicles between players
- **Upgrade Vehicles**: Increase vehicle power levels
- **Burn Vehicles**: Permanently remove vehicles from circulation

### 🏪 Inventory System
- **Slot-Based Storage**: Organized garage slots for each vehicle
- **Capacity Tracking**: Monitor vehicle count per owner
- **Automatic Indexing**: Fast lookups for vehicle ownership and location

### 🔒 Security
- **Ownership Verification**: All operations require proper authorization
- **Error Handling**: Comprehensive validation for all transactions
- **Access Control**: Contract owner administrative privileges

## Contract Architecture

### Data Structures

#### Vehicles Map
Stores core vehicle information:
```clarity
{
  vehicle-id: uint,
  owner: principal,
  vehicle-type: string-ascii 50,
  model: string-ascii 100,
  rarity: string-ascii 20,
  power: uint,
  created-at: uint
}
```

#### Garage Inventory Map
Tracks vehicle placement in owner's garage:
```clarity
{
  owner: principal,
  slot: uint,
  vehicle-id: uint
}
```

## Functions

### Public Functions

#### `mint-vehicle`
Creates a new NFT vehicle and adds it to the caller's garage.

**Parameters:**
- `vehicle-type` (string-ascii 50): Type of vehicle (e.g., "Sports Car", "SUV")
- `model` (string-ascii 100): Vehicle model name
- `rarity` (string-ascii 20): Rarity tier (e.g., "Common", "Rare", "Legendary")
- `power` (uint): Initial power rating

**Returns:** `(ok vehicle-id)` or error

**Example:**
```clarity
(contract-call? .GarageVault mint-vehicle 
  "Sports Car" 
  "Thunder Bolt 3000" 
  "Legendary" 
  u950)
```

#### `transfer-vehicle`
Transfers a vehicle from the caller to another player.

**Parameters:**
- `vehicle-id` (uint): ID of the vehicle to transfer
- `recipient` (principal): Address of the recipient

**Returns:** `(ok true)` or error

**Example:**
```clarity
(contract-call? .GarageVault transfer-vehicle 
  u1 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `upgrade-vehicle-power`
Increases the power rating of a vehicle.

**Parameters:**
- `vehicle-id` (uint): ID of the vehicle to upgrade
- `additional-power` (uint): Amount of power to add

**Returns:** `(ok true)` or error

**Example:**
```clarity
(contract-call? .GarageVault upgrade-vehicle-power u1 u100)
```

#### `burn-vehicle`
Permanently removes a vehicle from circulation.

**Parameters:**
- `vehicle-id` (uint): ID of the vehicle to burn

**Returns:** `(ok true)` or error

**Example:**
```clarity
(contract-call? .GarageVault burn-vehicle u1)
```

#### `set-platform-fee`
**(Admin Only)** Sets the platform fee.

**Parameters:**
- `new-fee` (uint): New fee amount

**Returns:** `(ok true)` or error

### Read-Only Functions

#### `get-vehicle`
Retrieves vehicle information by ID.

**Parameters:**
- `vehicle-id` (uint)

**Returns:** Vehicle data or `none`

#### `get-vehicle-in-slot`
Gets the vehicle ID stored in a specific garage slot.

**Parameters:**
- `owner` (principal)
- `slot` (uint)

**Returns:** Vehicle ID or `none`

#### `get-owner-vehicle-count`
Returns the number of vehicles owned by an address.

**Parameters:**
- `owner` (principal)

**Returns:** `{ count: uint }`

#### `get-total-vehicles`
Returns the total number of vehicles minted.

**Returns:** `uint`

#### `get-total-garages`
Returns the total number of active garages.

**Returns:** `uint`

#### `get-platform-fee`
Returns the current platform fee.

**Returns:** `uint`

#### `is-vehicle-owner`
Checks if a caller owns a specific vehicle.

**Parameters:**
- `vehicle-id` (uint)
- `caller` (principal)

**Returns:** `bool`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Operation restricted to contract owner |
| u101 | `err-not-found` | Vehicle not found |
| u102 | `err-unauthorized` | Caller is not the vehicle owner |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-invalid-vehicle` | Invalid vehicle data |
| u105 | `err-garage-full` | Garage has reached maximum capacity (50 vehicles) |

## Constants

- `max-vehicles-per-garage`: u50 - Maximum vehicles per owner
- `contract-owner`: The deployer's address

## Deployment

1. Deploy the contract to Stacks blockchain
2. Contract owner address is automatically set to deployer
3. Initial state: 0 vehicles, 0 garages

## Usage Example

### Complete Flow

```clarity
;; 1. Mint your first vehicle
(contract-call? .GarageVault mint-vehicle 
  "Motorcycle" 
  "Shadow Rider 500" 
  "Rare" 
  u750)
;; Returns: (ok u1)

;; 2. Check your vehicle count
(contract-call? .GarageVault get-owner-vehicle-count tx-sender)
;; Returns: { count: u1 }

;; 3. Get vehicle details
(contract-call? .GarageVault get-vehicle u1)
;; Returns vehicle data

;; 4. Upgrade the vehicle
(contract-call? .GarageVault upgrade-vehicle-power u1 u150)
;; New power: 900

;; 5. Transfer to another player
(contract-call? .GarageVault transfer-vehicle 
  u1 
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

## Security Considerations

- **Ownership Checks**: All vehicle operations verify caller ownership
- **Capacity Limits**: Prevents garage overflow with max 50 vehicles
- **Immutable Owner**: Contract owner is set at deployment and cannot be changed
- **No Reentrancy**: Pure Clarity design prevents reentrancy attacks

## Development

### Testing

Test all functions thoroughly before mainnet deployment:
- Minting vehicles with various attributes
- Transfer operations between multiple addresses
- Upgrade functionality
- Burn operations
- Boundary conditions (garage full, invalid IDs)

### Integration

To integrate with a frontend:
1. Use Stacks.js library
2. Connect user wallet (Hiro Wallet, Xverse)
3. Call contract functions via `callReadOnlyFunction` and `openContractCall`
4. Display vehicle inventory from read-only functions

## Support

For issues, questions, or contributions, please open an issue on the project repository.

---

**Built with ❤️ on Stacks Blockchain**