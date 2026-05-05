// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {GovernanceToken} from "../src/GovernanceToken.sol";
import {MyGovernor} from "../src/MyGovernor.sol";
import {TimelockController} from "@openzeppelin/contracts/governance/TimelockController.sol";
import {Box} from "../src/Box.sol";
import {TokenVesting} from "../src/TokenVesting.sol";
import {Treasury} from "../src/Treasury.sol";
import {IVotes} from "@openzeppelin/contracts/governance/utils/IVotes.sol";

contract DeployDAO is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envOr("PRIVATE_KEY", uint256(0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80));
        address deployer = vm.addr(deployerPrivateKey);

        vm.startBroadcast(deployerPrivateKey);

        // Addresses for distribution
        address team = deployer; // Placeholder
        address community = address(0x456); // Placeholder
        address liquidity = address(0x789); // Placeholder

        uint256 initialSupply = 1000000 * 1e18;

        // 1. Deploy Timelock
        address[] memory proposers = new address[](0);
        address[] memory executors = new address[](1);
        executors[0] = address(0);
        TimelockController timelock = new TimelockController(2 days, proposers, executors, deployer);

        // 2. Deploy Treasury controlled by the timelock
        Treasury treasury = new Treasury(address(timelock));

        // 3. Deploy Governance Token
        GovernanceToken token = new GovernanceToken(
            "Governance Token",
            "GT",
            initialSupply,
            deployer, // Mint team tokens to deployer temporarily for vesting setup
            address(treasury),
            community,
            liquidity
        );

        // 4. Deploy Governor
        MyGovernor governor = new MyGovernor(IVotes(address(token)), timelock);

        // 5. Set roles
        timelock.grantRole(timelock.PROPOSER_ROLE(), address(governor));
        timelock.grantRole(timelock.EXECUTOR_ROLE(), address(0));
        timelock.revokeRole(timelock.DEFAULT_ADMIN_ROLE(), deployer);

        // 6. Deploy Box
        Box box = new Box(address(timelock));

        // 7. Deploy Vesting and transfer tokens
        TokenVesting vesting = new TokenVesting(address(token), team, block.timestamp, 365 days);
        require(token.transfer(address(vesting), (initialSupply * 40) / 100), "Team transfer failed");

        vm.stopBroadcast();

        console.log("GovernanceToken deployed at:", address(token));
        console.log("TimelockController deployed at:", address(timelock));
        console.log("Treasury deployed at:", address(treasury));
        console.log("MyGovernor deployed at:", address(governor));
        console.log("Box deployed at:", address(box));
        console.log("TokenVesting deployed at:", address(vesting));
    }
}
