A blockchain-based carbon emissions tracking system for transportation and logistics, built on the Stacks blockchain using Clarity smart contracts.

## Overview

Transit Carbon enables organizations to measure, track, and manage CO₂ emissions for individual shipments and transportation activities. The system provides transparent, immutable records of carbon impact across supply chains.

## Features

- **Shipment Registration**: Record shipments with detailed transport information
- **CO₂ Calculation**: Automatic carbon emissions calculation based on distance, weight, and transport mode
- **Emission Tracking**: Monitor cumulative emissions per organization
- **Offset Management**: Track carbon offset purchases and applications
- **Audit Trail**: Complete immutable history of all shipments and offsets
- **Multi-modal Support**: Support for various transport modes (truck, rail, ship, air)

## Smart Contract Functions

### Public Functions

- `register-shipment`: Register a new shipment with transport details
- `calculate-emissions`: Calculate CO₂ emissions for a shipment
- `purchase-offset`: Purchase carbon offset credits
- `apply-offset`: Apply offset credits to reduce emissions
- `update-transport-mode`: Modify shipment transport mode

### Read-Only Functions

- `get-shipment`: Retrieve shipment details
- `get-organization-emissions`: Get total emissions for an organization
- `get-offset-balance`: Check available offset credits
- `get-shipment-count`: Total shipments in the system
- `get-emission-rate`: Get CO₂ emission rate for a transport mode

## Transport Modes & Emission Rates

- **Truck**: 62 g CO₂/ton-km
- **Rail**: 22 g CO₂/ton-km
- **Ship**: 16 g CO₂/ton-km
- **Air**: 500 g CO₂/ton-km

## Getting Started

### Prerequisites

- Clarinet CLI
- Node.js and npm

### Installation

```bash
cd transit-carbon
npm install
```

### Testing

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet integrate
```

## Project Structure

```
transit-carbon/
├── contracts/
│   └── transit-carbon.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
└── README.md
```

## Use Cases

- Logistics companies tracking fleet emissions
- E-commerce platforms measuring shipping impact
- Supply chain sustainability reporting
- Carbon credit marketplaces
- ESG compliance and reporting

## License

MIT
