pragma solidity ^0.8.20;

library UtilLib {
    function _getSignerFromPubKey(bytes memory pubKey) internal view returns (address) {
        require(pubKey.length == 64, "not ecdsa pubKey");
        address signer = address(uint160(uint256(keccak256(pubKey))));
        return signer;
    }
}
