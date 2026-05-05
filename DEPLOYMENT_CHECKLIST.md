# Post-Deployment Verification Checklist

## Contracts
- [ ] Verify `GovernanceToken.sol` on the block explorer
- [ ] Verify `TokenVesting.sol` on the block explorer
- [ ] Verify `MyGovernor.sol` on the block explorer
- [ ] Verify `Treasury.sol` on the block explorer
- [ ] Verify `Box.sol` on the block explorer

## Roles and Permissions
- [ ] Confirm `TimelockController` is the owner of `Treasury`
- [ ] Confirm `MyGovernor` has `PROPOSER_ROLE`
- [ ] Confirm `EXECUTOR_ROLE` is open to `address(0)` or an approved executor
- [ ] Confirm deployer/admin roles are revoked after setup

## Functional Checks
- [ ] Confirm token supply distribution matches 40/30/20/10 split
- [ ] Confirm team tokens are locked in `TokenVesting`
- [ ] Confirm delegation works on the governance token
- [ ] Confirm proposal creation, voting, queuing, and execution flow works
- [ ] Confirm `Box.store(uint256)` can only be executed through governance

## Verified Links
- `GovernanceToken`: _add explorer link after deployment_
- `TokenVesting`: _add explorer link after deployment_
- `MyGovernor`: _add explorer link after deployment_
- `Treasury`: _add explorer link after deployment_
- `Box`: _add explorer link after deployment_

## Monitoring Plan
- Track `ProposalCreated`, `VoteCast`, `ProposalQueued`, and `ProposalExecuted` events
- Alert on `TimelockController` role changes
- Alert on large treasury outflows and unexpected `TreasuryParameterUpdated` events
- Watch token delegation changes for sudden voting-power concentration
- Review failed proposal execution attempts and repeated revert patterns
