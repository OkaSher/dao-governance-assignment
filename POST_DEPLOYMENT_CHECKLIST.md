# Monitoring Plan

- Monitor `ProposalCreated`, `VoteCast`, `ProposalQueued`, and `ProposalExecuted` events.
- Monitor `TimelockController` role grants, revocations, and delay updates.
- Monitor treasury ETH and token outflows from `Treasury.sol`.
- Alert on abnormal delegation spikes or abrupt voting power concentration.
- Track proposal success rate, quorum failures, and execution failures.
- Review explorer verification status for each contract after deployment.
