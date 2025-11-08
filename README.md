# Collaborative AI Model Training Smart Contract

A decentralized smart contract built on Stacks blockchain enabling transparent, incentivized AI model training through community contributions.

## Overview

This Clarity smart contract facilitates collaborative AI model development by allowing creators to establish training projects, contributors to submit data, and validators to verify contributions before reward distribution.

## Key Features

### 🎯 Core Functionality
- **Model Creation**: Launch AI training projects with customizable reward pools
- **Data Contribution**: Submit training data with quality scores
- **Verification System**: Multi-validator approach for contribution approval
- **Automated Rewards**: Quality-based reward calculation and distribution
- **Reputation Tracking**: Track contributor performance and earnings
- **Fund Management**: Dynamic pool funding and withdrawal capabilities

### 🔒 Security Features
- Input validation for all user-submitted data
- Authorization checks for sensitive operations
- Duplicate contribution prevention
- Status-based access control
- Balance verification before transfers

## Contract Architecture

### Data Structures

**Models Map**
- Stores training project metadata
- Tracks total contributions and reward pools
- Manages project status and quality thresholds

**Contributions Map**
- Records individual data submissions
- Links contributors to specific models
- Stores quality scores and verification status

**Contributor Stats**
- Aggregates user performance metrics
- Tracks total contributions and rewards
- Maintains reputation scores

**Model Validators**
- Manages authorized verifiers per model
- Enables multi-validator governance

## Functions

### Public Functions

#### `create-model`
```clarity
(create-model (name (string-ascii 50)) (description (string-ascii 200)) 
              (reward-pool uint) (min-quality uint))
```
Creates a new AI training model with specified parameters.
- **name**: Model identifier (1-50 chars)
- **description**: Model details (1-200 chars)
- **reward-pool**: STX amount for contributor rewards
- **min-quality**: Minimum acceptable quality score (0-100)

#### `contribute-data`
```clarity
(contribute-data (model-id uint) (data-hash (string-ascii 64)) (quality-score uint))
```
Submit training data to a specific model.
- **model-id**: Target model identifier
- **data-hash**: SHA-256 hash of contribution (64 chars)
- **quality-score**: Self-assessed quality (must meet minimum threshold)

#### `verify-contribution`
```clarity
(verify-contribution (model-id uint) (contributor principal))
```
Validator-only function to approve contributions and trigger rewards.
- Calculates reward based on quality score
- Transfers STX to contributor
- Updates contributor statistics

#### `add-validator`
```clarity
(add-validator (model-id uint) (validator principal))
```
Model creator adds authorized validators.

#### `update-model-status`
```clarity
(update-model-status (model-id uint) (new-status (string-ascii 20)))
```
Change model status (e.g., "active", "paused", "completed").

#### `add-funds-to-pool`
```clarity
(add-funds-to-pool (model-id uint) (amount uint))
```
Increase reward pool for existing models.

#### `withdraw-remaining-pool`
```clarity
(withdraw-remaining-pool (model-id uint))
```
Creator withdraws unused funds from completed models.

### Read-Only Functions

- `get-model`: Retrieve model details
- `get-contribution`: View specific contribution data
- `get-contributor-stats`: Check user statistics
- `has-contributed`: Verify contribution status
- `is-validator`: Check validator authorization
- `get-model-counter`: Total models created
- `get-platform-fee`: Current platform fee percentage

### Administrative Functions

- `set-min-contribution-reward`: Update minimum reward threshold
- `set-platform-fee`: Adjust platform fee (0-100%)

## Reward Calculation

Rewards are dynamically calculated using:
```
base_reward = reward_pool / (total_contributions + 1)
quality_multiplier = quality_score / 100
final_reward = base_reward * quality_multiplier
```

Higher quality scores receive proportionally larger rewards.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Admin-only function |
| u101 | err-not-found | Resource doesn't exist |
| u102 | err-unauthorized | Insufficient permissions |
| u103 | err-already-exists | Duplicate entry |
| u104 | err-invalid-amount | Invalid numerical value |
| u105 | err-insufficient-balance | Low balance |
| u106 | err-model-not-active | Model not accepting contributions |
| u107 | err-invalid-status | Invalid status transition |
| u108 | err-already-contributed | Duplicate contribution |
| u109 | err-invalid-quality | Quality score out of range |
| u110 | err-invalid-input | Malformed input data |

## Usage Example

### 1. Create Model
```clarity
(contract-call? .ai-training create-model 
  "Image Classifier" 
  "Training data for cat/dog classification" 
  u10000000 
  u70)
```

### 2. Contribute Data
```clarity
(contract-call? .ai-training contribute-data 
  u1 
  "a1b2c3d4e5f6...hash64chars" 
  u85)
```

### 3. Verify Contribution
```clarity
(contract-call? .ai-training verify-contribution 
  u1 
  'ST1CONTRIBUTOR...)
```

## Best Practices

1. **Model Creators**
   - Set realistic quality thresholds
   - Fund adequate reward pools
   - Add trusted validators
   - Monitor contribution quality

2. **Contributors**
   - Ensure data quality meets minimum standards
   - Use secure hash functions (SHA-256)
   - Track contribution status

3. **Validators**
   - Verify data authenticity before approval
   - Maintain objectivity in quality assessment
   - Timely verification to encourage participation

## Security Considerations

- All inputs validated before processing
- STX transfers use built-in `stx-transfer?`
- Authorization enforced at function level
- No external dependencies
- Immutable contract logic post-deployment

## Limitations

- Maximum 50 characters for model names
- 200 character limit for descriptions
- 64-character fixed-length data hashes
- One contribution per contributor per model
- Quality scores range: 0-100

## Future Enhancements

- Multi-token reward support
- Dispute resolution mechanism
- Contribution versioning
- Automated quality scoring
- Batch verification capabilities
