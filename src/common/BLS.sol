pragma solidity ^0.8.20;

import "../interfaces/common/IBLS.sol";

contract BLS is IBLS {
    using B12_381Lib for B12.Fp;
    using B12_381Lib for B12.Fp2;
    using B12_381Lib for B12.G2Point;
    using B12_381Lib for B12.PairingArg[];
    using B12 for B12.Fp;

    uint256 constant PUBLIC_KEY_LENGTH = 48;
    uint256 constant SIGNATURE_LENGTH = 96;

    uint8 constant MOD_EXP_PRECOMPILE_ADDRESS = 0x5;

    bytes1 constant BLS_BYTE_WITHOUT_FLAGS_MASK = bytes1(0x1f);
    string constant BLS_SIG_DST = "BLS_SIG_BLS12381G2_XMD:SHA-256_SSWU_RO_POP_";

    function verify(uint256[2] memory pubkey, bytes32 message, bytes memory signature)
        external
        view
        returns (bool success)
    {
        require(signature.length == SIGNATURE_LENGTH, "incorrectly sized signature");

        B12.Fp memory fp = B12.Fp(pubkey[0], pubkey[1]);
        B12.G1Point memory pk = fp.mapToG1();
        B12.G2Point memory sig = sigToCurve(signature);
        B12.G2Point memory messageOnCurve = hashToCurve(message);

        B12.PairingArg[] memory pairs = new B12.PairingArg[](2);
        pairs[0] = B12.PairingArg(pk, messageOnCurve);
        pairs[1] = B12.PairingArg(B12_381Lib.negativeP1(), sig);

        success = pairs.pairing();
    }

    function pubkeyAdd(uint256[2] memory a, uint256[2] memory b) external pure returns (uint256[2] memory c) {
        B12.Fp memory fp1 = B12.Fp(a[0], a[1]);
        B12.Fp memory fp2 = B12.Fp(b[0], b[1]);
        B12.Fp memory fp = fp1.fpAdd(fp2);
        c[0] = fp.a;
        c[1] = fp.b;
    }

    function expandMessage(bytes32 message) public pure returns (bytes memory) {
        bytes memory b0Input = new bytes(143);
        for (uint256 i = 0; i < 32; i++) {
            b0Input[i + 64] = message[i];
        }
        b0Input[96] = 0x01;
        for (uint256 i = 0; i < 44; i++) {
            b0Input[i + 99] = bytes(BLS_SIG_DST)[i];
        }

        bytes32 b0 = sha256(abi.encodePacked(b0Input));

        bytes memory output = new bytes(256);
        bytes32 chunk = sha256(abi.encodePacked(b0, bytes1(0x01), bytes(BLS_SIG_DST)));
        assembly {
            mstore(add(output, 0x20), chunk)
        }
        for (uint256 i = 2; i < 9; i++) {
            bytes32 input;
            assembly {
                input := xor(b0, mload(add(output, add(0x20, mul(0x20, sub(i, 2))))))
            }
            chunk = sha256(abi.encodePacked(input, bytes1(uint8(i)), bytes(BLS_SIG_DST)));
            assembly {
                mstore(add(output, add(0x20, mul(0x20, sub(i, 1)))), chunk)
            }
        }

        return output;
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

    // Reduce the number encoded as the big-endian slice of data[start:end] modulo the BLS12-381 field modulus.
    // Copying of the base is cribbed from the following:
    // https://github.com/ethereum/solidity-examples/blob/f44fe3b3b4cca94afe9c2a2d5b7840ff0fafb72e/src/unsafe/Memory.sol#L57-L74
    function reduceModulo(bytes memory data, uint256 start, uint256 end) private view returns (bytes memory) {
        uint256 length = end - start;
        assert(length >= 0);
        assert(length <= data.length);

        bytes memory result = new bytes(48);

        bool success;
        assembly {
            let p := mload(0x40)
            // length of base
            mstore(p, length)
            // length of exponent
            mstore(add(p, 0x20), 0x20)
            // length of modulus
            mstore(add(p, 0x40), 48)
            // base
            // first, copy slice by chunks of EVM words
            let ctr := length
            let src := add(add(data, 0x20), start)
            let dst := add(p, 0x60)
            for {} or(gt(ctr, 0x20), eq(ctr, 0x20)) { ctr := sub(ctr, 0x20) } {
                mstore(dst, mload(src))
                dst := add(dst, 0x20)
                src := add(src, 0x20)
            }
            // next, copy remaining bytes in last partial word
            let mask := sub(exp(256, sub(0x20, ctr)), 1)
            let srcpart := and(mload(src), not(mask))
            let destpart := and(mload(dst), mask)
            mstore(dst, or(destpart, srcpart))
            // exponent
            mstore(add(p, add(0x60, length)), 1)
            // modulus
            let modulusAddr := add(p, add(0x60, add(0x10, length)))
            mstore(modulusAddr, or(mload(modulusAddr), 0x1a0111ea397fe69a4b1ba7b6434bacd7)) // pt 1
            mstore(add(p, add(0x90, length)), 0x64774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab) // pt 2
            success :=
                staticcall(sub(gas(), 2000), MOD_EXP_PRECOMPILE_ADDRESS, p, add(0xB0, length), add(result, 0x20), 48)
            // Use "invalid" to make gas estimation work
            switch success
            case 0 { invalid() }
        }
        require(success, "call to modular exponentiation precompile failed");
        return result;
    }

    function convertSliceToFp(bytes memory data, uint256 start, uint256 end) private view returns (B12.Fp memory) {
        bytes memory fieldElement = reduceModulo(data, start, end);
        uint256 a = sliceToUint(fieldElement, 0, 16);
        uint256 b = sliceToUint(fieldElement, 16, 48);
        return B12.Fp(a, b);
    }

    function hashToField(bytes32 message) public view returns (B12.Fp2[2] memory result) {
        bytes memory some_bytes = expandMessage(message);
        result[0] = B12.Fp2(convertSliceToFp(some_bytes, 0, 64), convertSliceToFp(some_bytes, 64, 128));
        result[1] = B12.Fp2(convertSliceToFp(some_bytes, 128, 192), convertSliceToFp(some_bytes, 192, 256));
    }

    function hashToCurve(bytes32 message) public view returns (B12.G2Point memory) {
        B12.Fp2[2] memory messageElementsInField = hashToField(message);
        B12.G2Point memory firstPoint = messageElementsInField[0].mapToG2();
        B12.G2Point memory secondPoint = messageElementsInField[1].mapToG2();
        return firstPoint.g2Add(secondPoint);
    }

    function sigToCurve(bytes memory signature) public view returns (B12.G2Point memory) {
        signature[0] = signature[0] & BLS_BYTE_WITHOUT_FLAGS_MASK;
        uint256 aa = sliceToUint(signature, 48, 64);
        uint256 ab = sliceToUint(signature, 64, 96);
        uint256 ba = sliceToUint(signature, 0, 16);
        uint256 bb = sliceToUint(signature, 16, 48);
        B12.Fp2 memory fp2 = B12.Fp2(B12.Fp(aa, ab), B12.Fp(ba, bb));
        return fp2.mapToG2();
    }
}
