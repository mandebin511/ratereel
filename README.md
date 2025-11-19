
A decentralized film review DAO built on Stacks blockchain using Clarity smart contracts.

## Overview

RateReel enables a verified community of film enthusiasts to submit authentic movie critiques while maintaining accountability through blockchain-based reputation tracking. Members stake tokens to participate, earn credibility through quality contributions, and collectively moderate reviews through a decentralized governance system.

## Core Features

### Member Management
- Join the DAO by staking STX tokens
- Build reputation through verified reviews
- Track individual contribution history
- Suspend or ban members through governance votes

### Film Review System
- Submit comprehensive movie critiques with ratings (1-10 scale)
- Include detailed metadata (title, year, genre, director)
- Community validation through upvotes and downvotes
- Reputation-weighted scoring mechanism

### Governance & Moderation
- Propose actions (member suspension, review removal, parameter changes)
- Vote on proposals with reputation-based weight
- Automatic execution after voting period expires
- Transparent decision-making on-chain

### Reputation Economics
- Earn points for upvoted reviews
- Lose points for downvoted or removed content
- Higher reputation increases voting power
- Slashing mechanism for bad actors

## Technical Architecture

The smart contract implements:
- Membership registry with stake tracking
- Review storage with comprehensive metadata
- Proposal creation and voting mechanisms
- Reputation calculation engine
- Automated governance execution

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd ratereel
npm install
```

### Running Tests

```bash
clarinet test
```

### Checking Contract Syntax

```bash
clarinet check
```

## Contract Structure

- `ratereel.clar` - Main contract implementing all DAO functionality

## Configuration Files

- `Clarinet.toml` - Project configuration
- `package.json` - Dependencies and scripts
- `settings/` - Network-specific configurations

## Usage

### Joining the DAO

Members must stake the minimum required STX to join and gain voting rights.

### Submitting Reviews

Active members can submit film reviews with ratings and detailed critiques. Each review is permanently recorded on-chain.

### Community Moderation

Members vote on proposals to maintain quality standards, handle disputes, and adjust system parameters.

### Building Reputation

Consistently submitting quality reviews increases member reputation, which translates to greater influence in governance decisions.

## Security Considerations

- Stake requirements prevent spam
- Reputation system discourages malicious behavior
- Governance prevents single-point failures
- Slashing mechanisms protect community standards

## License

MIT
