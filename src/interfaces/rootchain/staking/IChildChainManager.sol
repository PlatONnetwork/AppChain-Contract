pragma solidity ^0.8.20;

/**
 * @title IChildChainManager
 *     @notice Abstract contract for managing supernets
 *     @dev Should be implemented with custom desired functionality
 */
interface IChildChainManager {
    /// @notice called when a new child chain is registered
    // function onInit(uint256 id) external;

    /// @notice called when a validator stakes
    function onStake(
        address validator,
        address owner,
        uint256 amount,
        uint256 commissionRate,
        bytes calldata pubKey,
        uint256[2] calldata blsKey
    ) external;

    function onAddStake(address validator, uint256 amount) external;

    function onDelegate(address validator, address delegater, uint256 amount) external;
}
