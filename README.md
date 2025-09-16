# 🎣 Tokenized Micro-Insurance for Fishermen

> ⛈️ Instant storm-triggered payouts to protect vulnerable fishing livelihoods

## 🌊 Overview

This smart contract provides micro-insurance protection for fishermen through automated, blockchain-based payouts triggered by verified storm events. When storms hit, fishermen with active policies can claim instant compensation without paperwork or lengthy processing times.

## ✨ Key Features

- 🏪 **Policy Creation**: Fishermen can create insurance policies with customizable premiums and coverage
- ⚡ **Instant Payouts**: Automated claim processing when storms are verified
- 🌪️ **Storm Reporting**: Community-based storm intensity reporting system
- 🔒 **Secure Verification**: Owner-verified storm events prevent fraud
- 💰 **Pool Management**: Transparent premium pooling and balance tracking

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Stacks blockchain

### Installation

```bash
git clone https://github.com/your-username/Tokenized-Micro-Insurance-for-Fishermen.git
cd Tokenized-Micro-Insurance-for-Fishermen
clarinet check
```

## 📋 Usage Instructions

### For Fishermen 🎣

#### 1. Create an Insurance Policy
```clarity
(contract-call? .Tokenized-Micro-Insurance-for-Fishermen create-policy u1000000 u5000000 u4320)
```
- `premium`: Amount to pay (in microSTX)
- `coverage`: Payout amount if claim approved (in microSTX)  
- `duration-blocks`: Policy validity period (blocks)

#### 2. Check Policy Status
```clarity
(contract-call? .Tokenized-Micro-Insurance-for-Fishermen get-policy u1)
```

#### 3. Claim Storm Payout
```clarity
(contract-call? .Tokenized-Micro-Insurance-for-Fishermen claim-payout u1 u1)
```
- `policy-id`: Your policy ID
- `storm-id`: Verified storm event ID

### For Community Members 🌊

#### Report Storm Events
```clarity
(contract-call? .Tokenized-Micro-Insurance-for-Fishermen report-storm u85)
```
- `intensity`: Storm intensity (must exceed threshold, default 80)

### For Contract Owner 👑

#### Verify Storm Reports  
```clarity
(contract-call? .Tokenized-Micro-Insurance-for-Fishermen verify-storm u1)
```

#### Update Storm Threshold
```clarity
(contract-call? .Tokenized-Micro-Insurance-for-Fishermen update-storm-threshold u90)
```

## 🔍 Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-policy` | Get policy details by ID |
| `get-storm` | Get storm event details |
| `get-fisherman-policies` | List policies for a fisherman |
| `get-pool-balance` | Current contract STX balance |
| `get-total-pool` | Total premiums collected |
| `is-policy-active` | Check if policy is currently active |
| `get-contract-info` | Complete contract state overview |

## 🛡️ Security Features

- ✅ Owner-only storm verification prevents false claims
- ✅ Time-bound policies with automatic expiration
- ✅ One claim per policy prevents double-spending
- ✅ Premium validation ensures proper funding
- ✅ Emergency withdrawal for contract owner

## 📊 Example Workflow

1. **🎣 Fisherman** creates policy: 1 STX premium, 5 STX coverage, 30-day duration
2. **⛈️ Storm hits** with intensity 85 (above threshold 80)  
3. **👥 Community member** reports the storm
4. **👑 Contract owner** verifies the storm event
5. **🎣 Fisherman** claims payout and receives 5 STX instantly
6. **✅ Policy marked** as claimed, preventing re-use

## 🧪 Testing

```bash
clarinet test
```

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📜 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For questions or support, please open an issue in the GitHub repository.

---

*Built with ❤️ for fishing communities worldwide* 🌍
