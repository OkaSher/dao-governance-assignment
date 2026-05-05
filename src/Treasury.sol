// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract Treasury is Ownable {
    using SafeERC20 for IERC20;

    event EtherReceived(address indexed sender, uint256 amount);
    event EtherTransferred(address indexed to, uint256 amount);
    event TokenTransferred(address indexed token, address indexed to, uint256 amount);
    event TreasuryParameterUpdated(bytes32 indexed key, uint256 previousValue, uint256 newValue);

    mapping(bytes32 => uint256) private _parameters;

    constructor(address initialOwner) Ownable(initialOwner) {}

    receive() external payable {
        emit EtherReceived(msg.sender, msg.value);
    }

    function treasuryBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function tokenBalance(address token) external view returns (uint256) {
        return IERC20(token).balanceOf(address(this));
    }

    function transferEther(address payable to, uint256 amount) external onlyOwner {
        require(to != address(0), "Recipient cannot be 0");
        require(address(this).balance >= amount, "Insufficient ether");
        (bool success,) = to.call{value: amount}("");
        require(success, "Ether transfer failed");
        emit EtherTransferred(to, amount);
    }

    function transferToken(address token, address to, uint256 amount) external onlyOwner {
        require(token != address(0), "Token cannot be 0");
        require(to != address(0), "Recipient cannot be 0");
        IERC20(token).safeTransfer(to, amount);
        emit TokenTransferred(token, to, amount);
    }

    function setParameter(bytes32 key, uint256 value) external onlyOwner {
        uint256 previousValue = _parameters[key];
        _parameters[key] = value;
        emit TreasuryParameterUpdated(key, previousValue, value);
    }

    function parameter(bytes32 key) external view returns (uint256) {
        return _parameters[key];
    }
}
