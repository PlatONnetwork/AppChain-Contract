pragma solidity ^0.8.20;

// for Initializable
event Initialized(uint8 version);

// for OwnableUpgradeable
event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

// for StakeManager
event StakeAdded(address indexed validator, uint256 amount);

event StakeRemoved(address indexed validator, uint256 amount);

event StakeWithdrawn(address indexed validator, address indexed recipient, uint256 amount);

event DelegationAdded(address indexed validator, address indexed delegator, uint256 amount);

event DelegationRemoved(address indexed validator, address indexed delegator, uint256 amount);

event DelegationWithdrawn(address indexed validator, address indexed recipient, uint256 amount);

event ValidatorStakeSlashed(address indexed validator, uint256 amount);

// for CustomChildChainManager
event ValidatorRegistered(address indexed validator, address owner, bytes pubKey, bytes blsKey);

event ValidatorDeactivated(address indexed validator);

event GenesisFinalized(uint256 amountValidators);

event StakingEnabled();

// for DepositManager
event TokenDeposit(address indexed token, address indexed recipient, address depositor, uint256 amount);

event TokenWithdraw(address indexed token, address indexed recipient, address withdrawer, uint256 amount);

// for WithdrawHandler
event MintableTokenDeposit(address indexed token, address indexed recipient, address depositor, uint256 amount);

event MintableTokenWithdraw(address indexed token, address indexed recipient, address withdrawer, uint256 amount);

// for CheckpointManager
event CheckpointSubmitted(uint64 indexed epoch, uint64 indexed blockNumber, bytes32 eventRoot);

// for ExitHelper
event ExitProcessed(uint256 indexed id, bool indexed success, bytes returnData);

// for StateSender
event StateSynced(uint256 indexed id, address indexed sender, address indexed receiver, bytes data);

// for RegistryFactory
event ChildChainCreated(
    uint256 indexed chainId,
    address stateSender,
    address checkpointManager,
    address exitHelper,
    address childChainManager,
    address stakeManager,
    address depositManager,
    address withdrawHandler
);

// for RegistryManager
event RegistryFactorySet(address _factory);

// for RegistryManagerChildData
event ContractAdded(bytes32 indexed key, uint256 id, address _contract);
