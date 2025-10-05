# Orbix Smart Contracts - Polygon Network# Orbix Payment Contracts

This directory contains Orbix smart contracts migrated from Aptos Move to Polygon Solidity.This directory contains the Aptos Move smart contracts for the Orbix payment system.

## 🔄 Migration Summary## Contracts

**From:** Aptos Move → **To:** Polygon Solidity### 1. Payment Processor (`payment_processor.move`)

- **PaymentProcessor**: Handles payroll, VAT refunds, and bulk paymentsHandles general payments including:

- **VATRefundProcessor**: Manages VAT refund claims and processing- Single payments (payroll, individual transfers)

- Bulk payments (mass payroll processing)

## 📁 Project Structure- Payment history tracking

- Event emission for transaction monitoring

````

contracts/### 2. VAT Refund Processor (`vat_refund.move`)

├── sources/Specialized contract for VAT refund processing:

│   ├── PaymentProcessor.sol      # Main payment processing contract- VAT refund claim submission

│   └── VATRefundProcessor.sol    # VAT refund management contract- Document verification (via hash storage)

├── scripts/- Approval/rejection workflow

│   └── deploy.js                 # Deployment script- VAT calculation utilities

├── test/- Refund statistics tracking

│   ├── PaymentProcessor.test.js

│   └── VATRefundProcessor.test.js## Deployment

├── hardhat.config.js            # Hardhat configuration

├── package.json                 # Node.js dependencies### Prerequisites

└── .env.example                 # Environment variables template1. Install Aptos CLI: https://aptos.dev/cli-tools/aptos-cli-tool/install-aptos-cli

```2. Create an Aptos account: `aptos init`

3. Fund your account with testnet APT: https://faucet.testnet.aptoslabs.com/

## 🚀 Quick Start

### Deploy to Testnet

### 1. Install Dependencies

```bash```bash

cd contracts# Navigate to contracts directory

npm installcd contracts

````

# Compile the contracts

### 2. Set Up Environmentaptos move compile

```bash

cp .env.example .env# Deploy to testnet

# Edit .env with your private key and API keysaptos move publish --profile testnet

```

# Initialize the payment processor

### 3. Compile Contractsaptos move run --function-id default::payment_processor::initialize --profile testnet

````bash

npx hardhat compile# Initialize the VAT refund processor

```aptos move run --function-id default::vat_refund::initialize --profile testnet

````

### 4. Run Tests

```````bash### Deploy to Mainnet

npx hardhat test

``````bash

# Deploy to mainnet (ensure you have mainnet profile configured)

### 5. Deploy to Polygonaptos move publish --profile mainnet

```bash

# Deploy to Mumbai testnet# Initialize contracts

npx hardhat run scripts/deploy.js --network mumbaiaptos move run --function-id default::payment_processor::initialize --profile mainnet

aptos move run --function-id default::vat_refund::initialize --profile mainnet

# Deploy to Polygon mainnet```

npx hardhat run scripts/deploy.js --network polygon

```## Contract Addresses



## 📋 Contract FeaturesAfter deployment, update the contract addresses in your frontend configuration:



### PaymentProcessor.sol### Testnet

- ✅ Native MATIC payments- Contract Address: `0x...` (update after deployment)

- ✅ ERC20 token payments

- ✅ Bulk payment processing### Mainnet

- ✅ Payment history tracking- Contract Address: `0x...` (update after deployment)

- ✅ Access control

- ✅ Emergency functions## Usage Examples

- ✅ Pausable functionality

### Process a Single Payment

### VATRefundProcessor.sol

- ✅ VAT refund claim submission```bash

- ✅ Document hash storage (IPFS integration ready)aptos move run \

- ✅ Approval/rejection workflow  --function-id default::payment_processor::process_payment \

- ✅ Multiple VAT rates support  --type-args 0x1::aptos_coin::AptosCoin \

- ✅ Receipt number validation  --args address:0x123... u64:1000000 string:"APT" string:"payroll" string:"emp_001" \

- ✅ Refund statistics  --profile testnet

- ✅ Emergency functions```



## 🔧 Key Differences from Move### Submit VAT Refund



| Feature | Move (Aptos) | Solidity (Polygon) |```bash

|---------|--------------|-------------------|aptos move run \

| **Currency** | AptosCoin | MATIC + ERC20 tokens |  --function-id default::vat_refund::submit_vat_refund \

| **Gas** | Gas units | Gas price in Gwei |  --args string:"VAT123456" string:"INV001" u64:10000000 u64:2000000 string:"APT" string:"doc_hash_123" \

| **Events** | EventHandle | Events with indexed parameters |  --profile testnet

| **Storage** | Global storage | Contract storage mappings |```

| **Permissions** | Resource ownership | OpenZeppelin Access Control |

| **Safety** | Move's resource safety | ReentrancyGuard + Pausable |### Process Bulk Payment



## 🔐 Security Features```bash

aptos move run \

- **ReentrancyGuard**: Prevents reentrancy attacks  --function-id default::payment_processor::process_bulk_payment \

- **Pausable**: Emergency stop functionality  --type-args 0x1::aptos_coin::AptosCoin \

- **Ownable**: Owner-only administrative functions  --args "vector<address>:[0x123..., 0x456...]" "vector<u64>:[1000000, 2000000]" string:"APT" \

- **Custom Errors**: Gas-efficient error handling  --profile testnet

- **Input Validation**: Comprehensive parameter checking```



## 📊 Gas Optimization## Testing



- Custom errors instead of require stringsRun the Move unit tests:

- Efficient storage layouts

- Optimized loops and operations```bash

- OpenZeppelin's battle-tested librariesaptos move test

```````

## 🌐 Network Configuration

## Integration

### Polygon Mainnet

- **RPC**: `https://polygon-rpc.com/`Update your frontend `utils/aptos.ts` to use these contract functions instead of mock implementations.

- **Chain ID**: 137

- **Currency**: MATICKey integration points:

- **Explorer**: https://polygonscan.com/1. Replace mock `sendPayment` with contract calls

2. Replace mock `sendBulkPayment` with bulk contract calls

### Mumbai Testnet3. Add VAT refund submission functionality

- **RPC**: `https://rpc-mumbai.maticvigil.com/`4. Integrate payment history from contract events

- **Chain ID**: 800015. Add proper error handling for contract failures

- **Currency**: MATIC (testnet)

- **Explorer**: https://mumbai.polygonscan.com/## Security Considerations

- **Faucet**: https://faucet.polygon.technology/

1. **Access Control**: Only authorized accounts can process refunds

## 📈 Usage Examples2. **Amount Validation**: All amounts are validated before processing

3. **Event Logging**: All transactions emit events for auditing

### Deploy and Use PaymentProcessor4. **Resource Management**: Proper resource handling to prevent attacks

```javascript5. **Overflow Protection**: Safe math operations to prevent overflow

// Deploy

const PaymentProcessor = await ethers.getContractFactory("PaymentProcessor");## Monitoring

const processor = await PaymentProcessor.deploy();

Monitor contract activity through:

// Process payment1. Aptos Explorer: https://explorer.aptoslabs.com

await processor.processPayment(2. Event streams from the contract

  recipientAddress,3. View functions for real-time data

  "MATIC",4. Transaction history queries
  0, // PaymentType.Payroll
  "EMP001",
  { value: ethers.utils.parseEther("1.0") }
);
```

### Deploy and Use VATRefundProcessor

```javascript
// Deploy
const VATRefundProcessor = await ethers.getContractFactory(
  "VATRefundProcessor"
);
const vatProcessor = await VATRefundProcessor.deploy();

// Submit VAT refund
await vatProcessor.submitVATRefund(
  "VAT123456",
  "REC001",
  ethers.utils.parseEther("100"), // Bill amount
  ethers.utils.parseEther("20"), // VAT amount
  "MATIC",
  "QmHashOfDocument"
);
```

## 🔍 Verification

After deployment, verify contracts on Polygonscan:

```bash
npx hardhat verify --network polygon <CONTRACT_ADDRESS>
```

## 📄 License

MIT License - see LICENSE file for details.
