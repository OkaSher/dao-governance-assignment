// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {GovernanceToken} from "../src/GovernanceToken.sol";
import {TokenVesting} from "../src/TokenVesting.sol";

contract Task1Test is Test {
    GovernanceToken public token;
    TokenVesting public vesting;

    address public team = address(0x1);
    address public treasury = address(0x2);
    address public community = address(0x3);
    address public liquidity = address(0x4);
    address public user1 = address(0x5);
    address public user2 = address(0x6);

    uint256 public constant INITIAL_SUPPLY = 1000000 * 1e18;
    uint256 public constant VESTING_DURATION = 365 days;

    function setUp() public {
        // To handle the circular dependency in a simple way for tests:
        // 1. Deploy token with placeholders
        // 2. Deploy vesting with token address
        // 3. (In a real scenario, we might mint to vesting)
        
        // For this assignment, let's assume the team tokens are minted to a "team_wallet" 
        // which then puts them into vesting, or we mint directly to the vesting contract.
        
        // Let's find a way to get the vesting address before token deployment if we want to mint in constructor.
        // Or just mint to deployer and distribute.
        
        token = new GovernanceToken(
            "Governance Token",
            "GT",
            INITIAL_SUPPLY,
            address(this), // Temporarily mint team tokens to this contract
            treasury,
            community,
            liquidity
        );

        uint256 teamAmount = (INITIAL_SUPPLY * 40) / 100;
        vesting = new TokenVesting(address(token), team, block.timestamp, VESTING_DURATION);
        require(token.transfer(address(vesting), teamAmount), "Transfer to vesting failed");
    }

    function testInitialDistribution() public view {
        assertEq(token.balanceOf(address(vesting)), (INITIAL_SUPPLY * 40) / 100);
        assertEq(token.balanceOf(treasury), (INITIAL_SUPPLY * 30) / 100);
        assertEq(token.balanceOf(community), (INITIAL_SUPPLY * 20) / 100);
        assertEq(token.balanceOf(liquidity), (INITIAL_SUPPLY * 10) / 100);
    }

    function testDelegation() public {
        uint256 amount = 100 * 1e18;
        deal(address(token), user1, amount);
        
        assertEq(token.getVotes(user1), 0);
        
        vm.prank(user1);
        token.delegate(user1);
        
        assertEq(token.getVotes(user1), amount);
    }

    function testVotingPowerSnapshots() public {
        uint256 amount = 100 * 1e18;
        deal(address(token), user1, amount);
        
        vm.prank(user1);
        token.delegate(user1);
        
        uint256 block1 = block.number;
        vm.roll(block1 + 1);
        
        assertEq(token.getPastVotes(user1, block1), amount);
        
        vm.prank(user1);
        require(token.transfer(user2, 40 * 1e18), "Transfer to user2 failed");
        
        uint256 block2 = block.number;
        vm.roll(block2 + 1);
        
        assertEq(token.getPastVotes(user1, block2), 60 * 1e18);
    }

    function testVestingSchedule() public {
        uint256 teamAmount = (INITIAL_SUPPLY * 40) / 100;
        
        // At start
        assertEq(vesting.vestedAmount(block.timestamp), 0);
        
        // Halfway
        vm.warp(block.timestamp + VESTING_DURATION / 2);
        assertEq(vesting.vestedAmount(block.timestamp), teamAmount / 2);
        
        // End
        vm.warp(block.timestamp + VESTING_DURATION / 2);
        assertEq(vesting.vestedAmount(block.timestamp), teamAmount);
        
        // Release
        vesting.release();
        assertEq(token.balanceOf(team), teamAmount);
    }

    function testPermit() public {
        uint256 privateKey = 0xABC;
        address owner = vm.addr(privateKey);
        address spender = address(0xDEAD);
        uint256 value = 100 * 1e18;
        uint256 deadline = block.timestamp + 1 hours;

        bytes32 structHash = keccak256(
            abi.encode(
                keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"),
                owner,
                spender,
                value,
                token.nonces(owner),
                deadline
            )
        );

        bytes32 digest = keccak256(
            abi.encodePacked(
                "\x19\x01",
                token.DOMAIN_SEPARATOR(),
                structHash
            )
        );

        (uint8 v, bytes32 r, bytes32 s) = vm.sign(privateKey, digest);

        token.permit(owner, spender, value, deadline, v, r, s);
        assertEq(token.allowance(owner, spender), value);
    }

    function testTransferVotingPower() public {
        uint256 amount = 100 * 1e18;
        deal(address(token), user1, amount);
        
        vm.prank(user1);
        token.delegate(user1);
        
        vm.prank(user2);
        token.delegate(user2);
        
        assertEq(token.getVotes(user1), amount);
        assertEq(token.getVotes(user2), 0);
        
        vm.prank(user1);
        require(token.transfer(user2, 40 * 1e18), "Transfer to user2 failed");
        
        assertEq(token.getVotes(user1), 60 * 1e18);
        assertEq(token.getVotes(user2), 40 * 1e18);
    }

    function testMultipleDelegations() public {
        uint256 amount = 100 * 1e18;
        deal(address(token), user1, amount);
        deal(address(token), user2, amount);
        
        vm.prank(user1);
        token.delegate(user1);
        
        vm.prank(user2);
        token.delegate(user1);
        
        assertEq(token.getVotes(user1), 200 * 1e18);
    }

    function testVestingBeforeStart() public {
        // Deploy a new vesting contract starting in the future
        TokenVesting futureVesting = new TokenVesting(address(token), team, block.timestamp + 100, VESTING_DURATION);
        deal(address(token), address(futureVesting), 1000 * 1e18);
        
        assertEq(futureVesting.vestedAmount(block.timestamp), 0);
        vm.expectRevert("No tokens to release");
        futureVesting.release();
    }
}
