## Summary

This pull request adds two Clarity smart contracts to enable decentralized coordination for urban beekeeping cooperatives. The contracts provide on-chain infrastructure for hive management, honey sales, equipment sharing, and disease tracking.

## Contracts Implemented

### 1. hive-registry.clar (250 lines)

A comprehensive registry system for managing beehive data:

- **Hive Registration**: Track location (lat/long coordinates), colony counts, and status
- **Production Tracking**: Record honey production by period with quantity and quality grades
- **Health Inspections**: Document colony health assessments, disease detection, and inspection notes
- **Authorization**: Owner-based access control with optional steward delegation
- **Query Functions**: Retrieve hive details, production history, and inspection records

**Key Features:**
- Validates geographic coordinates and colony count ranges
- Maintains per-hive production and inspection history
- Supports hive activation/deactivation for seasonal management
- Tracks up to 50 hives per owner, 100 production records and 100 inspections per hive

### 2. honey-marketplace.clar (389 lines)

A decentralized marketplace for cooperative resource management:

- **Direct Sales Platform**: Create honey listings with quantity, pricing, and quality grades
- **Sales Recording**: Track transactions with automatic inventory management
- **Equipment Cost Sharing**: Coordinate group purchases with participant tracking
- **Disease Alert System**: Broadcast regional disease warnings with severity levels
- **Contribution Management**: Monitor equipment pool participation and payment status

**Key Features:**
- Automatic listing closure when inventory is depleted
- Fair cost splitting for shared equipment purchases
- Regional disease alert aggregation
- Flexible listing management (update, deactivate, reactivate)
- Complete transaction history for audit trails

## Technical Details

**Language**: Clarity 2.0  
**Framework**: Clarinet  
**Testing**: All contracts pass `clarinet check` with zero errors

### Data Structures

Both contracts use efficient map-based storage:
- Principal-indexed ownership tracking
- ID-based entity lookups
- List aggregation for historical records

### Security Considerations

- No cross-contract calls (reduced attack surface)
- Explicit authorization checks on all state mutations
- Input validation on all public functions
- Read-only functions for safe data access

## Testing

```bash
clarinet check
```

All contracts validated successfully with proper type checking.

## Usage Examples

### Registering a Hive
```clarity
(contract-call? .hive-registry register-hive 
  40750000  ;; latitude (40.75° N)
  -73980000 ;; longitude (73.98° W)
  "Brooklyn Rooftop"
  u3) ;; 3 colonies
```

### Creating a Honey Listing
```clarity
(contract-call? .honey-marketplace create-listing
  u10        ;; 10 kg
  u5000000   ;; 5 STX per kg
  "Grade-A"
  "Raw wildflower honey from urban hives")
```

### Recording a Disease Alert
```clarity
(contract-call? .honey-marketplace create-disease-alert
  "Varroa Mites"
  "High"
  "Brooklyn"
  "Confirmed infestation in multiple hives. Immediate treatment recommended.")
```

## Benefits

1. **Transparency**: Immutable record of all cooperative activities
2. **Traceability**: Complete provenance tracking from hive to consumer
3. **Efficiency**: Reduced overhead through direct peer-to-peer transactions
4. **Collaboration**: Shared equipment costs reduce barriers to entry
5. **Responsiveness**: Real-time disease alerts protect colony health

## Future Enhancements

Potential additions in future iterations:
- NFT certificates for honey batches
- Automated payment handling via STX transfers
- Multi-signature approval for equipment purchases
- Integration with IoT sensors for automated data collection
- Governance token for cooperative decision-making

## Changes Made

- ✅ Created `hive-registry.clar` with full hive management functionality
- ✅ Created `honey-marketplace.clar` with marketplace and alert features
- ✅ Added test scaffolding for both contracts
- ✅ Updated `Clarinet.toml` with contract configurations
- ✅ Validated all contracts with `clarinet check`
