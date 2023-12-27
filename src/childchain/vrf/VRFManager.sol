pragma solidity ^0.8.20;

import "../../interfaces/childchain/vrf/IVRFManager.sol";

contract VRFManager is IVRFManager {
    function pushNonceAndProof(bytes calldata nonceAndProof) external {}
}
