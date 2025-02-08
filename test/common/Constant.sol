pragma solidity ^0.8.20;

contract Constant {
    // common options:
    uint256 constant chainId = 31338;
    uint256 constant childChainId = 12306;

    uint256 constant adminPrivateKey = uint256(0x5e453267510176fe826c6852bc11408a5d4875e93019be51172be5f6136718b1);
    address constant admin = 0xA9BB6c15C58EF8EDf98E810c32427982e46993E0;

    uint256 constant newAdminPrivateKey = uint256(0x985117805090656613ae19743879efe4cff76049de03516debf41926313e3629);
    address constant newAdmin = 0xee11cdb1f9eEe2eB40D2CF99b4fa7D782aE582A6;

    uint256 constant minterPrivateKey = uint256(0x31a372c197c7c5d6856bfac311a66f179bdc3bda20e78030b0fef90e40cbc83f);
    address constant minter = 0x244A0A1d21f21167c17e04EBc5FA33c885990674;
    uint256 constant burnerPrivateKey = uint256(0x58bdc54eb2aa3a92e5a36fae01d23b7626fa89116a41e01ca3c6cb18799aee3d);
    address constant burner = 0x6966f881B3Ee9074b0783CC614e3864e380B8b27;
    uint256 constant rescuerPrivateKey = uint256(0xdb81ac68891890ec33021264ce81f9b5f9296a9fd95cdc785655db3066db2c08);
    address constant rescuer = 0xcC03603436Bc0Edd1e0661379f3Aa289ae967597;
    uint256 constant pauserPrivateKey = uint256(0xd14ca7a30bc2921ddb89ea2f6c52393f91e794cd9c3c994f547eb7edeb092fd1);
    address constant pauser = 0xaC5faE80468DcC49D404d0625609C031B9AF2cb7;
    uint256 constant ownerPrivateKey = uint256(0x6c272ea8f04a13efb176c2e5e7e3843eddc910d11f8bb94c4ac5c22cc85b02a2);
    address constant owner = 0xE7279FB1621b9E08EC264Fc70b271fF5C190D1c3;
    uint256 constant newOwnerPrivateKey = uint256(0x2048571627de761088f2f369306f9c231e6c7ab94be1f0a0c979776a2f424328);
    address constant newOwner = 0xc4dc5dAD36fF9b8cB694E79238ECbe76ab13BcEc;
    uint256 constant alicePrivateKey = uint256(0x9a9afb6a8e2384e4cce14824d15162bba2eed7e31df846ff77d697fed8cba0c1);
    address constant alice = 0x75Bf6E76D3dB629f46da549D49C9ea821CE8e9A9;
    uint256 constant bobPrivateKey = uint256(0x9747a0294186b8fef20ec1e4341a10c87840b18a8930b84c4c5dcd97799ba0bc);
    address constant bob = 0x55937b3ae7a34F551e5aFa5BA51Fba4eD9f8FeD7;
    uint256 constant gavinPrivateKey = uint256(0xcdbaf218f6332bfa630ec2abc7a8bc450b2e8746133d84450dfc2234fdfb83ef);
    address constant gavin = 0x1eEEBc3900803a28ca6E68Eb98FDeCf98350D97B;
    uint256 constant kallyPrivateKey = uint256(0xc08dbf2c9aaf5dc3cd5ce5349e754de086202a5f352a512851a4f174ac246198);
    address constant kally = 0x8719beDE472E67642b88DbA9aD1b1b9dc05CC60e;
    uint256 constant emmaPrivateKey = uint256(0x40566af8625c93f95c5e1ea9aa42642bcbdd64fe4fe7926283d04173cb842189);
    address constant emma = 0xE03701ea2248C7ca2Fed1e655ff3C803C7267302;
    uint256 constant lisaPrivateKey = uint256(0x55ef7a25bba3449344d8a1e525ba3ca4999bdc763be4efaf9e94a4de396f8370);
    address constant lisa = 0x10506aB975D36aa781B77C1Ce204F46e8f87dA57;

    address constant emptyRegistryFactoryAddress = address(0);
    address constant emptyCheckpointManagerAddress = address(0);
    address constant emptyDepositManagerAddress = address(0);
    address constant emptyWithdrawManagerAddress = address(0);
    address constant emptyGovernanceHandlerAddress = address(0);

    bytes constant emptyBytes = bytes("");
    string constant emptyStr = "";
    address constant zeroAddr = address(0);
    bytes32 constant empty32 = bytes32(0);
    uint256 constant uint256Max = type(uint256).max;

    uint256 constant minStake = 100000000;
    uint256 constant minDelegate = 100;

    // zero signature
    bytes zeroSignature = "00000000000000000000000000000000000000000000000000000000000000000";

    // precompiled contract address of childchain
    /**
     * StateSenderAddress     = common.HexToAddress("0x1000000000000000000000000000000000000001")
     * StateReceiverAddress   = common.HexToAddress("0x1000000000000000000000000000000000000002")
     * StateSyncAddress       = common.HexToAddress("0x1000000000000000000000000000000000000003")
     * VRFHandlerAddress      = common.HexToAddress("0x1000000000000000000000000000000000000004")
     * StageManagerAddress    = common.HexToAddress("0x1000000000000000000000000000000000000005")
     * StakeHandlerAddress    = common.HexToAddress("0x1000000000000000000000000000000000000006")
     * RewardManagerAddress   = common.HexToAddress("0x1000000000000000000000000000000000000007")
     * DepositHandlerAddress  = common.HexToAddress("0x1000000000000000000000000000000000000008")
     * WithdrawManagerAddress = common.HexToAddress("0x1000000000000000000000000000000000000009")
     */
    address constant childStakeHandler = address(0x1000000000000000000000000000000000000006);
    address constant childDepositHandler = address(0x1000000000000000000000000000000000000008);
    address constant childWithdrawManager = address(0x1000000000000000000000000000000000000009);
    address constant childGovernanceManager = address(0x100000000000000000000000000000000000000A);

    bytes32 constant STAKE_SIG = keccak256("STAKE");
    bytes32 constant ADDSTAKE_SIG = keccak256("ADDSTAKE");
    bytes32 constant UNSTAKE_SIG = keccak256("UNSTAKE");
    bytes32 constant SLASH_SIG = keccak256("SLASH");
    bytes32 constant DELEGATE_SIG = keccak256("DELEGATE");
    bytes32 constant UNDELEGATE_SIG = keccak256("UNDELEGATE");

    //
}
