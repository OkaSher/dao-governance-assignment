// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

contract TokenVesting {
    using SafeERC20 for IERC20;

    IERC20 public immutable token;
    address public immutable beneficiary;
    uint256 public immutable start;
    uint256 public immutable duration;

    uint256 public released;

    event TokensReleased(uint256 amount);

    constructor(address _token, address _beneficiary, uint256 _start, uint256 _duration) {
        require(_token != address(0), "Token address cannot be 0");
        require(_beneficiary != address(0), "Beneficiary address cannot be 0");
        token = IERC20(_token);
        beneficiary = _beneficiary;
        start = _start;
        duration = _duration;
    }

    function release() public {
        uint256 releasable = vestedAmount(uint256(block.timestamp)) - released;
        require(releasable > 0, "No tokens to release");

        released += releasable;
        token.safeTransfer(beneficiary, releasable);

        emit TokensReleased(releasable);
    }

    function vestedAmount(uint256 timestamp) public view returns (uint256) {
        uint256 totalAllocation = token.balanceOf(address(this)) + released;

        if (timestamp < start) {
            return 0;
        } else if (timestamp >= start + duration) {
            return totalAllocation;
        } else {
            return (totalAllocation * (timestamp - start)) / duration;
        }
    }
}
