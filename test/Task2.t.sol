// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {MyGovernor} from "../src/MyGovernor.sol";
import {GovernanceToken} from "../src/GovernanceToken.sol";
import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";
import {Box} from "../src/Box.sol";
import {IVotes} from "@openzeppelin/contracts/governance/utils/IVotes.sol";

contract Task2Test is Test {
    MyGovernor public governor;
    GovernanceToken public token;
    TimelockController public timelock;
    Box public box;

    address public proposer = address(0x1);
    address public voter1 = address(0x2);
    address public voter2 = address(0x3);
    address public receiver = address(0x4);

    uint256 public constant INITIAL_SUPPLY = 1000000 * 1e18;
    uint256 public constant MIN_DELAY = 2 days;

    function setUp() public {
        token = new GovernanceToken(
            "Governance Token",
            "GT",
            INITIAL_SUPPLY,
            address(this),
            address(this),
            address(this),
            address(this)
        );

        address[] memory proposers = new address[](0);
        address[] memory executors = new address[](1);
        executors[0] = address(0); // Anyone can execute

        timelock = new TimelockController(MIN_DELAY, proposers, executors, address(this));
        governor = new MyGovernor(IVotes(address(token)), timelock);

        bytes32 proposerRole = timelock.PROPOSER_ROLE();
        bytes32 executorRole = timelock.EXECUTOR_ROLE();
        
        timelock.grantRole(proposerRole, address(governor));
        timelock.grantRole(executorRole, address(0)); 

        box = new Box(address(timelock));

        deal(address(token), proposer, 11000 * 1e18);
        vm.prank(proposer);
        token.delegate(proposer);

        deal(address(token), voter1, 50000 * 1e18);
        vm.prank(voter1);
        token.delegate(voter1);

        vm.roll(block.number + 1);
    }

    function testFullGovernanceLifecycle() public {
        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 42);
        string memory description = "Store 42 in Box";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);

        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter1);
        governor.castVote(proposalId, 1);

        vm.roll(block.number + governor.votingPeriod() + 1);
        bytes32 descriptionHash = keccak256(bytes(description));
        governor.queue(targets, values, calldatas, descriptionHash);

        vm.warp(block.timestamp + MIN_DELAY + 1);
        governor.execute(targets, values, calldatas, descriptionHash);

        assertEq(box.retrieve(), 42);
    }

    function testProposalToTransferTokensFromTreasury() public {
        deal(address(token), address(timelock), 1000 * 1e18);

        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(token);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("transfer(address,uint256)", receiver, 500 * 1e18);
        string memory description = "Transfer 500 GT";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);

        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter1);
        governor.castVote(proposalId, 1);
        vm.roll(block.number + governor.votingPeriod() + 1);
        
        bytes32 descriptionHash = keccak256(bytes(description));
        governor.queue(targets, values, calldatas, descriptionHash);
        vm.warp(block.timestamp + MIN_DELAY + 1);
        governor.execute(targets, values, calldatas, descriptionHash);

        assertEq(token.balanceOf(receiver), 500 * 1e18);
    }

    function testDelegateeVotesOnBehalfOfDelegator() public {
        address delegator = address(0x100);
        deal(address(token), delegator, 10000 * 1e18);
        vm.prank(delegator);
        token.delegate(voter1);
        vm.roll(block.number + 1);

        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 99);
        string memory description = "Store 99";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);
        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter1);
        governor.castVote(proposalId, 1);

        (, uint256 forVotes,) = governor.proposalVotes(proposalId);
        assertEq(forVotes, 60000 * 1e18);
    }

    function testQuorumNotMet() public {
        deal(address(token), voter2, 1000 * 1e18);
        vm.prank(voter2);
        token.delegate(voter2);
        vm.roll(block.number + 1);

        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 1);
        string memory description = "Quorum test";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);
        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter2);
        governor.castVote(proposalId, 1);
        vm.roll(block.number + governor.votingPeriod() + 1);
        assertEq(uint256(governor.state(proposalId)), 3); // Defeated
    }

    function testProposalDefeated() public {
        deal(address(token), voter2, 50000 * 1e18);
        vm.prank(voter2);
        token.delegate(voter2);
        vm.roll(block.number + 1);

        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 1);
        string memory description = "Defeat test";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);
        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter2);
        governor.castVote(proposalId, 0); // Against
        vm.roll(block.number + governor.votingPeriod() + 1);
        assertEq(uint256(governor.state(proposalId)), 3); // Defeated
    }

    function testProposerBelowThresholdFails() public {
        address weakProposer = address(0x999);
        deal(address(token), weakProposer, 1000 * 1e18);
        vm.prank(weakProposer);
        token.delegate(weakProposer);
        vm.roll(block.number + 1);

        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 1);
        
        vm.prank(weakProposer);
        vm.expectRevert();
        governor.propose(targets, values, calldatas, "Below threshold");
    }

    function testExecuteBeforeTimelockDelayFails() public {
        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 42);
        string memory description = "Delay test";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);
        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter1);
        governor.castVote(proposalId, 1);
        vm.roll(block.number + governor.votingPeriod() + 1);
        
        bytes32 descriptionHash = keccak256(bytes(description));
        governor.queue(targets, values, calldatas, descriptionHash);
        
        vm.expectRevert();
        governor.execute(targets, values, calldatas, descriptionHash);
    }

    function testMultipleVotersContribution() public {
        address voterX = address(0x10);
        address voterY = address(0x11);
        deal(address(token), voterX, 25000 * 1e18);
        deal(address(token), voterY, 25000 * 1e18);
        vm.prank(voterX);
        token.delegate(voterX);
        vm.prank(voterY);
        token.delegate(voterY);
        vm.roll(block.number + 1);

        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 1);
        string memory description = "Multiple voters";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);
        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voterX);
        governor.castVote(proposalId, 1);
        vm.prank(voterY);
        governor.castVote(proposalId, 1);

        (, uint256 forVotes,) = governor.proposalVotes(proposalId);
        assertEq(forVotes, 50000 * 1e18);
    }

    function testAbstainVote() public {
        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 1);
        string memory description = "Abstain test";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);
        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter1);
        governor.castVote(proposalId, 2);

        (,, uint256 abstainVotes) = governor.proposalVotes(proposalId);
        assertEq(abstainVotes, 50000 * 1e18);
    }

    function testTimelockOnlyAuthorizedCanExecute() public {
        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 1);
        string memory description = "Authorized test";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);
        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter1);
        governor.castVote(proposalId, 1);
        vm.roll(block.number + governor.votingPeriod() + 1);
        
        bytes32 descriptionHash = keccak256(bytes(description));
        governor.queue(targets, values, calldatas, descriptionHash);
        vm.warp(block.timestamp + MIN_DELAY + 1);

        // By default, anyone can execute (executorRole = address(0))
        // So this should succeed
        governor.execute(targets, values, calldatas, descriptionHash);
        assertEq(box.retrieve(), 1);

        // Now, if we revoke executorRole from everyone (address(0)) and don't grant to governor
        timelock.revokeRole(timelock.EXECUTOR_ROLE(), address(0));
        
        // Next proposal should fail to execute because governor doesn't have the role
        description = "Should fail";
        vm.prank(proposer);
        proposalId = governor.propose(targets, values, calldatas, description);
        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter1);
        governor.castVote(proposalId, 1);
        vm.roll(block.number + governor.votingPeriod() + 1);
        
        descriptionHash = keccak256(bytes(description));
        governor.queue(targets, values, calldatas, descriptionHash);
        vm.warp(block.timestamp + MIN_DELAY + 1);

        vm.expectRevert(); // Governor will fail when calling timelock
        governor.execute(targets, values, calldatas, descriptionHash);
    }

    function testUpdateTimelockDelayThroughGovernance() public {
        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(timelock);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("updateDelay(uint256)", 3 days);
        string memory description = "Update delay";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);
        vm.roll(block.number + governor.votingDelay() + 1);
        vm.prank(voter1);
        governor.castVote(proposalId, 1);
        vm.roll(block.number + governor.votingPeriod() + 1);
        
        bytes32 descriptionHash = keccak256(bytes(description));
        governor.queue(targets, values, calldatas, descriptionHash);
        vm.warp(block.timestamp + MIN_DELAY + 1);
        governor.execute(targets, values, calldatas, descriptionHash);

        assertEq(timelock.getMinDelay(), 3 days);
    }

    function testStateTransitions() public {
        address[] memory targets = new address[](1);
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        targets[0] = address(box);
        values[0] = 0;
        calldatas[0] = abi.encodeWithSignature("store(uint256)", 1);
        string memory description = "State test";

        vm.prank(proposer);
        uint256 proposalId = governor.propose(targets, values, calldatas, description);
        
        assertEq(uint256(governor.state(proposalId)), 0); // Pending
        vm.roll(block.number + governor.votingDelay() + 1);
        assertEq(uint256(governor.state(proposalId)), 1); // Active
        vm.prank(voter1);
        governor.castVote(proposalId, 1);
        vm.roll(block.number + governor.votingPeriod() + 1);
        assertEq(uint256(governor.state(proposalId)), 4); // Succeeded
    }
}
