pragma solidity 0.8.19;

import "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import "../../interfaces/rootchain/staking/IStakeManager.sol";
import "../../interfaces/rootchain/staking/IChildChainManager.sol";

abstract contract ChildChainManager is IChildChainManager, Initializable {
    // slither-disable-next-line naming-convention
    IStakeManager internal _stakeManager;
    uint256 public id; // child chain id

    modifier onlyStakeManager() {
        require(msg.sender == address(_stakeManager), "ChildChainManager: ONLY_STAKE_MANAGER");
        _;
    }

    // slither-disable-next-line naming-convention
    function __ChildChainManager_init(address newStakeManager) internal onlyInitializing {
        _stakeManager = IStakeManager(newStakeManager);
    }

    // function onInit(uint256 id_) external onlyStakeManager {
    //     require(id == 0, "ChildChainManager: CHAIN_ID_ALREADY_SET");
    //     // slither-disable-next-line events-maths
    //     id = id_;
    // }

    function onStake(address validator, uint256 amount, address benefit, bytes calldata pubKey, bytes calldata blsKey)
        external
        onlyStakeManager
    {
        // @todo maybe assert validator == pubKey.signer
        _onStake(validator, amount, benefit, pubKey, blsKey);
    }

    function _onStake(address validator, uint256 amount, address benefit, bytes calldata pubKey, bytes calldata blsKey)
        internal
        virtual;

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
