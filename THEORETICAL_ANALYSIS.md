# DAO Governance Research & Theoretical Analysis

## 1. Governance Models
### Token-Weighted Voting
- **Mechanism:** 1 Token = 1 Vote.
- **Tradeoffs:** High efficiency and alignment with financial stake, but prone to plutocracy (whale dominance).

### Quadratic Voting
- **Mechanism:** Cost of votes is the square of the number of votes (1 vote = 1 credit, 2 votes = 4 credits, etc.).
- **Tradeoffs:** Protects minority interests and gives more weight to the "intensity" of preference, but requires sybil-resistance (identity verification).

### Conviction Voting
- **Mechanism:** Voting power increases over time as a voter keeps their stake committed to a proposal.
- **Tradeoffs:** Prevents "flash" voting attacks and encourages long-term alignment, but is more complex to implement and slower to reach decisions.

## 2. Real-World DAO Analysis
### Uniswap (UNI)
- **Model:** Token-weighted voting.
- **Recent Proposal:** Deployment on BNB Chain.
- **Turnout/Outcome:** High turnout due to competition between bridges (LayerZero vs Wormhole). Proposal passed.

### MakerDAO
- **Model:** Token-weighted voting with a focus on executive votes and polling.
- **Analysis:** Highly sophisticated governance involving "Makers" who manage risk parameters for DAI.

## 3. Governance Attacks
### Beanstalk Governance Attack (April 2022)
- **What happened:** An attacker used a flash loan to gain majority voting power (via a "governance-weighted" asset) and passed a proposal to drain the treasury.
- **Prevention:** Implement `votingDelay`, use `ERC20Votes` with snapshots, and restrict flash-loanable assets from having governance power.

### Build Finance DAO Hostile Takeover
- **What happened:** A single actor gained enough tokens to pass a proposal that gave them control over the token minting and treasury.
- **Prevention:** High quorum requirements and "veto" periods.

## 4. Legal Considerations
- **Wyoming DAO LLC:** First US state to recognize DAOs as legal entities, providing limited liability to members.
- **EU MiCA:** Markets in Crypto-Assets regulation provides a framework for utility tokens and stablecoins, impacting how DAOs might need to register if they issue tokens in the EU.

## 5. Future of Governance
- **Optimistic Governance:** Actions are taken by default unless challenged (voted against).
- **veToken Models (Curve):** Lock tokens for "vote escrow" to gain more power and rewards.
- **Time-Weighted Voting:** Rewards long-term holders with more influence regardless of stake size.
