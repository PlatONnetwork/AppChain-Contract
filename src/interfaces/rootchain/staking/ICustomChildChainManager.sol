// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../../../lib/GenesisLib.sol";

// struct Validator {
//     bytes blsKey;
//     uint256 stake;
//     bool isWhitelisted;
//     bool isActive;
// }

struct Validator {
    address benefit;
    bytes pubKey;
    uint256[2] blsKey; // uint256[2]  blsKey(x,y)
    bool isActive;
}

interface ICustomChildChainManager {
    // event AddedToWhitelist(address indexed validator);
    // event RemovedFromWhitelist(address indexed validator);
    event ValidatorRegistered(address indexed validator, address benefit, bytes pubKey, uint256[2] blsKey);
    event ValidatorDeactivated(address indexed validator);
    event GenesisFinalized(uint256 amountValidators);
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

    /// @notice called by the childchain helpers to either release the stake of a validator or slash it
    /// @dev can only be synced from child after genesis
    function onL2StateReceive(uint256, /*id*/ address sender, bytes calldata data) external;

    /// @notice returns the genesis validator set with their balances
    function genesisSet() external view returns (GenesisValidator[] memory);

    /// @notice returns validator instance based on provided address
    function getValidator(address _validator) external view returns (Validator memory);
}
