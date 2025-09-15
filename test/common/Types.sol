pragma solidity ^0.8.20;

struct ValidatorInfo {
    bytes blsKey; // bls keySize: 48 bytes   --- uint256[2] blsKey(x,y)
    uint256 commissionRate;
    address owner;
    bytes pubKey; // ecdsa keySize: 64 bytes --- uint256[2] pubKey(x,y)
    uint256 stakeAmount;
}

struct ValidatorAddStakeOption {
    uint256 amount;
    address validatorAddr;
}
