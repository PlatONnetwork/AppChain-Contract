pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../../src/rootchain/registry/RegistryFactory.sol";
import "../../src/interfaces/rootchain/ICheckpointManager.sol";
import "../../src/rootchain/staking/StakeManager.sol";
import "../../src/interfaces/rootchain/staking/IStakeManager.sol";
import "forge-std/StdJson.sol";
import "forge-std/console.sol";

contract TestnetQuickStartScript is Script {
    using stdJson for string;

    struct ValidatorKey {
        address _address;
        bytes blsKey;
        bytes pubKey;
    }

    RegistryFactory internal _registryFactory;
    ICheckpointManager.Validator[] internal _genesisValidators;
    ValidatorStake[] internal _genesisValidatorStakes;

    function setUp() public {
        string memory root = vm.projectRoot();
        string memory path = string.concat(root, vm.envString("GENESIS_VALIDATORS_KEY_JSON_FILE"));
        string memory json = vm.readFile(path);
        bytes memory keys = vm.parseJson(json);

        ValidatorKey[] memory _genesisValidatorKeys = abi.decode(keys, (ICheckpointManager.Validator[]));
        for (uint256 i = 0; i < _genesisValidatorKeys.length; i++) {
            console.log("SETUP: genesis validator index", i);
            console.log("SETUP: genesises addr", _genesisValidatorKeys[i]._address);
            console.log("SETUP: genesises blsKey");
            console.logBytes(_genesisValidatorKeys[i].blsKey);
            console.log("SETUP: genesises pubKey");
            console.logBytes(_genesisValidatorKeys[i].pubKey);
        }
    }

    function run() external {}
}
