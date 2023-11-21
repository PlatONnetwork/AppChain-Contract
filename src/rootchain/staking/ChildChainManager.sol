pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import "../../interfaces/rootchain/staking/IStakeManager.sol";
import "../../interfaces/rootchain/staking/IChildChainManager.sol";

abstract contract ChildChainManager is IChildChainManager, Initializable {
    // slither-disable-next-line naming-convention
    IStakeManager internal _stakeManager;

    modifier onlyStakeManager() {
        require(msg.sender == address(_stakeManager), "ChildChainManager: ONLY_STAKE_MANAGER");
        _;
    }

    // slither-disable-next-line naming-convention
    function __ChildChainManager_init(address newStakeManager) internal onlyInitializing {
        _stakeManager = IStakeManager(newStakeManager);
    }

    function onStake(
        address validator,
        address owner,
        uint256 amount,
        uint256 commissionRate,
        bytes calldata pubKey,
        uint256[2] calldata blsKey
    ) external onlyStakeManager {
        // assert validator == pubKey.signer
        _onStake(validator, owner, amount, commissionRate, pubKey, blsKey);
    }

    function _onStake(
        address validator,
        address owner,
        uint256 amount,
        uint256 commissionRate,
        bytes calldata pubKey,
        uint256[2] calldata blsKey
    ) internal virtual;

    function onAddStake(address validator, uint256 amount) external {
        _onAddStake(validator, amount);
    }

    function _onAddStake(address validator, uint256 amount) internal virtual;

    function onDelegate(address validator, address delegater, uint256 amount) external {
        _onDelegate(validator, delegater, amount);
    }

    function _onDelegate(address validator, address delegater, uint256 amount) internal virtual;

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
