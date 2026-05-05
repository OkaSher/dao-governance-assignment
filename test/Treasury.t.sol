// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Treasury} from "../src/Treasury.sol";
import {GovernanceToken} from "../src/GovernanceToken.sol";

contract TreasuryTest is Test {
    Treasury public treasury;
    GovernanceToken public token;

    address public owner = address(0x1);
    address public recipient = address(0x2);

    function setUp() public {
        treasury = new Treasury(owner);
        token = new GovernanceToken(
            "Governance Token",
            "GT",
            1_000_000 ether,
            address(this),
            address(treasury),
            address(this),
            address(this)
        );
    }

    function testReceiveEther() public {
        vm.deal(address(this), 2 ether);
        (bool success,) = address(treasury).call{value: 1 ether}("");
        assertTrue(success);
        assertEq(address(treasury).balance, 1 ether);
    }

    function testOwnerCanTransferEther() public {
        vm.deal(address(treasury), 2 ether);
        vm.prank(owner);
        treasury.transferEther(payable(recipient), 1 ether);
        assertEq(recipient.balance, 1 ether);
    }

    function testNonOwnerCannotTransferEther() public {
        vm.deal(address(treasury), 2 ether);
        vm.expectRevert();
        treasury.transferEther(payable(recipient), 1 ether);
    }

    function testOwnerCanTransferToken() public {
        uint256 amount = 100 ether;
        vm.prank(owner);
        treasury.transferToken(address(token), recipient, amount);
        assertEq(token.balanceOf(recipient), amount);
    }

    function testNonOwnerCannotTransferToken() public {
        vm.expectRevert();
        treasury.transferToken(address(token), recipient, 1 ether);
    }

    function testSetParameter() public {
        bytes32 key = keccak256("reserveRatio");
        vm.prank(owner);
        treasury.setParameter(key, 25);
        assertEq(treasury.parameter(key), 25);
    }
}
