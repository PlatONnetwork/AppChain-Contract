pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../../src/rootchain/registry/RegistryFactory.sol";
import "../../src/interfaces/rootchain/staking/IStakeManager.sol";
import "../../src/interfaces/rootchain/staking/ICustomChildChainManager.sol";
import "../../src/interfaces/token/IChildToken.sol";
import "forge-std/StdJson.sol";
import "forge-std/console.sol";

contract StakeGenesisValidatorScript is Script {
    using stdJson for string;

    struct ValidatorKey {
        address _address;
        bytes blsKey;
        bytes pubKey;
    }

    RegistryFactory internal _registryFactory;
    ValidatorStake[] internal _genesisStakes;
    IStakeManager internal _stakeManager;
    ICustomChildChainManager internal _customChildChainManager;

    function setUp() public {
        address stakeOwner = vm.envAddress("STAKE_OWNER");
        uint256 stakeAmount = vm.envUint("STAKE_AMOUNT");
        uint256 commissionRate = vm.envUint("COMMISSION_RATE");

        string memory root = vm.projectRoot();
        string memory path = string.concat(root, vm.envString("GENESIS_VALIDATORS_KEY_JSON_FILE"));
        string memory json = vm.readFile(path);
        console.log("json", json);
        bytes memory keys = vm.parseJson(json);

        ValidatorKey[] memory _genesisValidatorKeys = abi.decode(keys, (ValidatorKey[]));

        //
        _genesisStakes = new ValidatorStake[](_genesisValidatorKeys.length);

        for (uint256 i = 0; i < _genesisValidatorKeys.length; i++) {
            // build validator stake for stake manager
            _genesisStakes[i] = ValidatorStake(
                stakeOwner,
                stakeAmount,
                commissionRate,
                _genesisValidatorKeys[i].pubKey,
                _genesisValidatorKeys[i].blsKey
            );
            // console.log("SETUP: genesises address", _genesisValidatorKeys[i]._address);
            // console.log("SETUP: genesises blsKey");
            // console.logBytes(_genesisValidatorKeys[i].blsKey);
            // console.log("SETUP: genesises pubKey");
            // console.logBytes(_genesisValidatorKeys[i].pubKey);
        }

        _registryFactory = RegistryFactory(vm.envAddress("REGISTRY_FACTORY"));
        _stakeManager = IStakeManager(vm.envAddress("STAKE_MANAGER"));
        _customChildChainManager = ICustomChildChainManager(vm.envAddress("CUSTOM_CHILDCHAIN_MAANAGER"));

        console.log("SETUP: REGISTRY_FACTORY", vm.envAddress("REGISTRY_FACTORY"));
        console.log("SETUP: _registryFactory", address(_registryFactory));
        console.log("SETUP: STAKE_MANAGER", vm.envAddress("STAKE_MANAGER"));
        console.log("SETUP: _stakeManager", address(_stakeManager));
        console.log("SETUP: CUSTOM_CHILDCHAIN_MAANAGER", vm.envAddress("CUSTOM_CHILDCHAIN_MAANAGER"));
        console.log("SETUP: _customChildChainManager", address(_customChildChainManager));

        console.log("range genesis validator stakes -------------------------------------------------");
        // for (uint256 i = 0; i < _genesisStakes.length; i++) {
        //     console.log("SETUP: genesis validator index", i);
        //     console.log("SETUP: genesises owner", _genesisStakes[i].owner);
        //     console.log("SETUP: genesises stakeAmount", _genesisStakes[i].stakeAmount);
        //     console.log("SETUP: genesises commissionRate", _genesisStakes[i].commissionRate);
        //     console.log("SETUP: genesises pubKey");
        //     console.logBytes(_genesisStakes[i].pubKey);
        //     console.log("SETUP: genesises blsKey");
        //     console.logBytes(_genesisStakes[i].blsKey);
        // }
    }

    function run() external {
        vm.startBroadcast();

        // mint token for genesis validator stake.
        // (NOTE: need to first set the `owner` account as a mint in the token contract and set a sufficient coin quota for the mint)
        IChildToken _token = IChildToken(vm.envAddress("TOKEN"));
        // use the owner account to mint coins for the owner.
        uint256 totalStakeAmount = vm.envUint("STAKE_AMOUNT") * _genesisStakes.length;
        _token.mint(vm.envAddress("OWNER"), totalStakeAmount);
        // approve
        _token.approve(address(_stakeManager), totalStakeAmount);

        // stake genesis validator
        for (uint256 i = 0; i < _genesisStakes.length; i++) {
            console.log("validator pubKey length", _genesisStakes[i].pubKey.length);
            _stakeManager.stakeFor(_genesisStakes[i]);
        }

        // finalizeGenesis status
        _customChildChainManager.finalizeGenesis();

        // NOTE: usually, this is where we deploy the childchain process

        // enable stake
        _customChildChainManager.enableStaking();

        console.log("stake genesis validators done~");

        vm.stopBroadcast();
    }
}
