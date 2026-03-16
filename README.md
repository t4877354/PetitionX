PetitionX is a decentralized petition platform built on the Stacks blockchain using Clarity smart contracts. It enables citizens to create, sign, and verify petitions in a transparent, immutable, and censorship-resistant manner.

## Features

### Core Functionality
- **Create Petitions**: Citizens can create new petitions with title, description, and signature requirements
- **Digital Signatures**: Users can digitally sign petitions using their Stacks wallet
- **Verification System**: Built-in verification to prevent duplicate signatures and ensure authenticity
- **Status Tracking**: Real-time tracking of petition status (active, completed, expired)
- **Transparency**: All petition data is stored on-chain for complete transparency

### Smart Contract Features
- **Immutable Records**: Once created, petition details cannot be altered
- **Time-based Expiry**: Petitions have configurable expiration dates
- **Signature Thresholds**: Petitions can set minimum signature requirements for completion
- **Anti-fraud**: Prevents users from signing the same petition multiple times
- **Public Access**: Anyone can view petition details and signature counts

## How It Works

1. **Petition Creation**: A user creates a petition by providing:
   - Title (max 100 characters)
   - Description (max 500 characters)  
   - Minimum signatures required
   - Expiration block height

2. **Signature Collection**: Citizens can sign petitions by:
   - Calling the sign-petition function with the petition ID
   - Each wallet can only sign once per petition
   - Signatures are recorded with block height and signer address

3. **Status Updates**: Petitions automatically update status based on:
   - Signature count vs. minimum requirement
   - Current block height vs. expiration
   - Active → Completed (when threshold met)
   - Active → Expired (when deadline passed)

4. **Verification**: Anyone can verify:
   - Total signature count
   - Individual signature validity
   - Petition authenticity
   - Current status

## Technical Architecture

### Smart Contract Structure
- **petition-core.clar**: Main contract containing all petition logic
- Data stored in maps for efficient retrieval
- Error handling with descriptive error codes
- Events emitted for frontend integration

### Data Types
- **Petitions**: Stored with unique sequential IDs
- **Signatures**: Mapped to petition ID and signer principal
- **Status Enum**: u1 (active), u2 (completed), u3 (expired)

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd PetitionX

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
clarinet test
```

### Usage

#### Creating a Petition
```clarity
(contract-call? .petition-core create-petition 
  "Save Our Parks" 
  "Petition to prevent development of city parks" 
  u1000 
  u1000000)
```

#### Signing a Petition
```clarity
(contract-call? .petition-core sign-petition u1)
```

#### Getting Petition Details
```clarity
(contract-call? .petition-core get-petition u1)
```

## Contract Functions

### Public Functions
- `create-petition`: Create a new petition
- `sign-petition`: Sign an existing petition
- `get-petition`: Retrieve petition details
- `get-signature-count`: Get current signature count
- `has-signed`: Check if address has signed petition
- `get-petition-status`: Get current petition status

### Read-Only Functions  
- `get-next-petition-id`: Get the next available petition ID
- `is-petition-active`: Check if petition is currently active
- `get-petition-signatures`: Get all signatures for a petition

## Security Features

- **Duplicate Prevention**: Each user can only sign once per petition
- **Immutable Records**: Petition details cannot be changed after creation
- **Time Validation**: Expired petitions cannot receive new signatures
- **Input Validation**: All inputs are validated for length and format
- **Access Control**: Only petition creators can modify certain aspects

## Testing

The project includes comprehensive tests covering:
- Petition creation and validation
- Signature collection and verification
- Status transitions and edge cases
- Error handling and security checks

Run tests with:
```bash
clarinet test
```

## Deployment

### Local Development
```bash
clarinet console
```

### Testnet Deployment
```bash
clarinet deploy --testnet
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Open an issue on GitHub
- Join our Discord community
- Check the documentation wiki

## Roadmap

- [ ] Web interface for easy petition management
- [ ] Mobile app integration
- [ ] Advanced analytics dashboard
- [ ] Integration with government APIs
- [ ] Multi-language support
- [ ] Email notifications system