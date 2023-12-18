pragma solidity ^0.8.20;

struct ValidatorKey {
    address _address;
    bytes blsKey;
    bytes blsUncompressedKey;
    bytes pubKey;
}
