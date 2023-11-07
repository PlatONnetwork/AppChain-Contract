// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "../../../lib/GenesisLib.sol";

struct Validator {
    bytes blsKey;
    uint256 stake;
    bool isWhitelisted;
    bool isActive;
}

/**
 * @title ICustomSupernetManager
 *     @notice Manages validator access and syncs voting power between the stake manager and validator set on the child chain
 *     @dev Implements the base SupernetManager contract
 */
interface ICustomSupernetManager {
    // event AddedToWhitelist(address indexed validator);
    // event RemovedFromWhitelist(address indexed validator);
    // event ValidatorRegistered(address indexed validator, bytes blsKey);
    event ValidatorDeactivated(address indexed validator);
    event GenesisFinalized(uint256 amountValidators);
    event StakingEnabled();

    error Unauthorized(string message);
    error InvalidSignature(address validator);

    /// @notice finalizes initial genesis validator set
    /// @dev only callable by owner
    function finalizeGenesis() external;

    /// @notice enables staking after successful initialisation of the child chain
    /// @dev only callable by owner
    function enableStaking() external;

    /// @notice Withdraws slashed token of slashed validators
    /// @dev only callable by owner
    function withdrawSlashedStake(address to) external;

    /// @notice called by the exit helpers to either release the stake of a validator or slash it
    /// @dev can only be synced from child after genesis
    function onL2StateReceive(uint256, /*id*/ address sender, bytes calldata data) external;

    /// @notice returns the genesis validator set with their balances
    function genesisSet() external view returns (GenesisValidator[] memory);

    /// @notice returns validator instance based on provided address
    function getValidator(address validator_) external view returns (Validator memory);
}
