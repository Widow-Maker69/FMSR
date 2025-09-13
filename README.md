# FMSR
### Fleet Maintenance and Service Records

A decentralized and immutable ledger for tracking vehicle maintenance and service history on the Stacks blockchain. This smart contract enables fleet managers to register vehicles and log service records, creating a transparent and verifiable history for each asset.

## Features

- **Vehicle Registration**: Register vehicles with VIN, make, model, year, and initial odometer
- **NFT Ownership**: Each vehicle record is represented as a unique NFT for ownership management
- **Service History**: Immutable logging of maintenance and service records
- **Ownership Transfer**: Transfer vehicle record ownership between parties
- **Comprehensive Validation**: Input validation for all data fields
- **Event Logging**: Detailed event emissions for tracking activities

## Contract Overview

### Core Components

#### Data Structures
- **Non-Fungible Token**: `vehicle-record-nft` - Represents ownership of vehicle records
- **Vehicles Map**: Stores core vehicle information (VIN, owner, make, model, year, odometer)
- **Service Records Map**: Stores detailed service history entries
- **VIN-to-ID Map**: Links Vehicle Identification Numbers to internal IDs

#### Constants
- **Error Codes**: Comprehensive error handling with specific error messages
- **Validation Limits**: Year range (1900-2100), maximum odometer reading (9,999,999)
- **String Limits**: Maximum lengths for various text fields

## Functions

### Public Functions

#### `register-vehicle`
Registers a new vehicle in the ledger and mints an NFT for ownership.

```clarity
(register-vehicle (vin (string-ascii 17)) (make (string-ascii 64)) (model (string-ascii 64)) (year uint) (initial-odometer uint))
```

**Parameters:**
- `vin`: 17-character Vehicle Identification Number
- `make`: Vehicle manufacturer (max 64 characters)
- `model`: Vehicle model (max 64 characters)  
- `year`: Manufacturing year (1900-2100)
- `initial-odometer`: Current odometer reading (max 9,999,999)

**Returns:** Vehicle ID on success

**Validations:**
- VIN must be exactly 17 characters
- Make and model cannot be empty
- Year must be within valid range
- VIN must not already be registered

#### `add-service-record`
Adds a new service record for a registered vehicle.

```clarity
(add-service-record (vehicle-id uint) (odometer uint) (service-type (string-utf8 128)) (notes (string-utf8 512)))
```

**Parameters:**
- `vehicle-id`: Internal vehicle ID
- `odometer`: Current odometer reading
- `service-type`: Description of service (max 128 characters)
- `notes`: Additional service details (max 512 characters)

**Authorization:** Only vehicle owner can add records

**Validations:**
- Odometer must be >= last recorded odometer
- Service type cannot be empty
- String length limits enforced

#### `transfer-vehicle-ownership`
Transfers ownership of a vehicle record to a new principal.

```clarity
(transfer-vehicle-ownership (vehicle-id uint) (new-owner principal))
```

**Authorization:** Only current owner can transfer ownership

### Read-Only Functions

#### `get-vehicle-details`
Retrieves complete vehicle information.

```clarity
(get-vehicle-details (vehicle-id uint))
```

#### `get-service-record`
Retrieves a specific service record.

```clarity
(get-service-record (vehicle-id uint) (record-index uint))
```

#### `get-id-for-vin`
Gets vehicle ID from VIN.

```clarity
(get-id-for-vin (vin (string-ascii 17)))
```

#### `get-vehicle-owner`
Gets the current owner of a vehicle record.

```clarity
(get-vehicle-owner (vehicle-id uint))
```

#### `get-total-vehicles`
Returns the total number of registered vehicles.

```clarity
(get-total-vehicles)
```

#### `get-vehicle-summary`
Gets vehicle details with record count summary.

```clarity
(get-vehicle-summary (vehicle-id uint))
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u300 | ERR-UNAUTHORIZED | Caller not authorized for this action |
| u301 | ERR-VEHICLE-NOT-FOUND | Vehicle ID does not exist |
| u302 | ERR-ALREADY-REGISTERED | VIN already registered |
| u303 | ERR-INVALID-ODOMETER | Invalid odometer reading |
| u304 | ERR-SERVICE-TYPE-TOO-LONG | Service type exceeds 128 characters |
| u305 | ERR-NOTES-TOO-LONG | Notes exceed 512 characters |
| u306 | ERR-NO-RECORDS-FOUND | No service records found |
| u307 | ERR-INVALID-VIN | Invalid VIN format |
| u308 | ERR-INVALID-YEAR | Year outside valid range |
| u309 | ERR-EMPTY-STRING | Required field is empty |
| u310 | ERR-INVALID-BLOCK-INFO | Block information error |

## Usage Examples

### Registering a Vehicle

```clarity
(contract-call? .fleet-service-ledger register-vehicle 
  "1HGBH41JXMN109186" 
  "Honda" 
  "Accord" 
  u2020 
  u50000)
```

### Adding a Service Record

```clarity
(contract-call? .fleet-service-ledger add-service-record 
  u1 
  u52000 
  u"Oil Change" 
  u"Changed oil and filter, checked fluid levels")
```

### Transferring Ownership

```clarity
(contract-call? .fleet-service-ledger transfer-vehicle-ownership 
  u1 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Events

The contract emits detailed events for tracking:

- **register-vehicle**: Vehicle registration with ID, owner, VIN, and block height
- **add-service-record**: Service record addition with vehicle ID, record index, odometer, and block height  
- **transfer-ownership**: Ownership transfer with vehicle ID, from/to principals, and block height

## Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v0.31.1 or compatible
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Installation

1. Clone the repository
2. Install Clarinet if not already installed
3. Run contract checks:

```bash
clarinet check
```

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Security Considerations

- **Access Control**: Functions are protected by ownership checks
- **Input Validation**: Comprehensive validation prevents invalid data
- **Immutable Records**: Service records cannot be modified once created
- **NFT Ownership**: Vehicle records are backed by NFTs for secure ownership transfer
- **Block Height Tracking**: All actions are timestamped with block heights

## Limitations

- Maximum odometer reading: 9,999,999
- VIN must be exactly 17 characters (standard format)
- Service records cannot be deleted or modified
- String length limits enforced for storage efficiency

## License

This smart contract is provided as-is for educational and development purposes. Please review and test thoroughly before production use.

## Contributing

Contributions are welcome! Please ensure all changes:
- Pass `clarinet check` validation
- Include appropriate tests
- Follow existing code style and documentation standards
- Maintain backward compatibility