// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "forge-std/console2.sol";
import "forge-std/Script.sol";
import {CheckpointManager} from "../src/rootchain/CheckpointManager.sol";
import {BLS} from "../src/common/BLS.sol";
import {ICheckpointManager} from "../src/interfaces/rootchain/ICheckpointManager.sol";

contract DeployCheckpoint is Script {
    function setUp() public {}

    function run() public returns (CheckpointManager checkpoint, BLS bls) {
        vm.startBroadcast();

        ICheckpointManager.Validator[] memory validators = genValidators();
        checkpoint = new CheckpointManager(msg.sender);
        bls = new BLS();
        checkpoint.initialize(bls, 101, validators);
        vm.stopBroadcast();
    }

    function genValidators() internal pure returns (ICheckpointManager.Validator[] memory validators) {
        validators = new ICheckpointManager.Validator[](3);
        bytes memory blsKeyBytes0 = abi.encodePacked(
            hex"09cf51f5816625ccdae5e5fdf1af8005d78b7af4e38d7bbb8f92d60a09453b8cdb1882259e0b5ed089a92d925e6391580651d4843610318820f613b7c9c3715eec66d30ad85208e9035a779a9e30126040a272151976169afa0182d787f49cb3"
                                                     );
        validators[0] = ICheckpointManager.Validator(address(0x81a48Ba80E6C23A85427890d893e53013d0eB31a), blsKeyBytes0);

        bytes memory blsKeyBytes1 = abi.encodePacked(
            hex"0a1e63e25d588a78d647492ccc543388344100664f413efa809d39e8b060b762d1e76c5795ebfefd17695f52df5ac78b00548524b97b1f4cba8c6c390e94ab3416c906ccb0097fe68be83bb5cac8ef5bcaf20015824f51914412aa9a1e873c44"
                                                     );
        validators[1] = ICheckpointManager.Validator(address(0x95947Da247F343c264ABc6edeABEC5AD96b062F8), blsKeyBytes1);

        bytes memory blsKeyBytes2 = abi.encodePacked(
            hex"0cddf2a69c25ded51b28453dd92061d04b213bb73e42d7ab13ef6a491b5b6ce9248dd2cf5128ef3ebd37ff6797f565d5134edb22a28c2d0a7ead19ed46744ab8bf81dc3af56694b28b8ca3473925692b1fe2fe73c39580a9730f9aa0a255c961"
                                                     );
        validators[2] = ICheckpointManager.Validator(address(0x9Ea1Fa973d33D188894ad9269CfC34cCDC348503), blsKeyBytes2);
    }

    function sliceToUint(bytes memory data, uint256 start, uint256 end) private pure returns (uint256) {
        uint256 length = end - start;
        assert(length >= 0);
        assert(length <= 32);

        uint256 result;
        for (uint256 i = 0; i < length; i++) {
            bytes1 b = data[start + i];
            result = result + (uint8(b) * 2 ** (8 * (length - i - 1)));
        }
        return result;
    }
}
