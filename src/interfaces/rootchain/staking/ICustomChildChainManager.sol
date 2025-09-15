// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../../../lib/GenesisLib.sol";
import "../IL2StateReceiver.sol";

struct Validator {
    address owner;
    bytes pubKey;
    bytes blsKey; //  blsKey(x,y)
    bool isActive;
}

interface ICustomChildChainManager is IL2StateReceiver {
    event ValidatorRegistered(address indexed validator, address owner, bytes pubKey, bytes blsKey);
    event ValidatorDeactivated(address indexed validator);
    event GenesisFinalized(uint256 validatorsCount);
    event StakingEnabled();

    error Unauthorized(string message);

    /// @notice finalizes initial genesis validator set
    /// @dev only callable by owner
    function finalizeGenesis() external;

    /// @notice enables staking after successful initialisation of the child chain
    /// @dev only callable by owner
    function enableStaking() external;

    /// @notice Withdraws slashed token of slashed validators
    /// @dev only callable by owner
    function withdrawSlashedStake(address to) external;

    /// @notice returns the genesis validator set with their balances
    function genesisSet() external view returns (GenesisValidator[] memory);

    /// @notice returns validator instance based on provided address
    function getValidator(address _validator) external view returns (Validator memory);
}
