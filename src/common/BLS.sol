pragma solidity ^0.8.20;

import "../interfaces/common/IBLS.sol";

contract BLS is IBLS {
    uint256 constant PUBLIC_KEY_LENGTH = 96;
    uint256 constant SIGNATURE_LENGTH = 192;

    uint8 constant MOD_EXP_PRECOMPILE_ADDRESS = 0x5;
    uint8 constant G1_ADD = 10;
    uint8 constant G1_MUL = 11;
    uint8 constant G1_MULTI_EXP = 12;
    uint8 constant G2_ADD = 13;
    uint8 constant G2_MUL = 14;
    uint8 constant G2_MULTI_EXP = 15;
    uint8 constant PAIRING = 16;
    uint8 constant MAP_TO_G1 = 17;
    uint8 constant MAP_TO_G2 = 18;

    bytes1 constant BLS_BYTE_WITHOUT_FLAGS_MASK = bytes1(0x1f);
    string constant BLS_SIG_DST = "BLS_SIG_BLS12381G2_XMD:SHA-256_SSWU_RO_POP_+";

    function verify(G1Point memory publicKey, bytes32 message, bytes memory signature)
        external
        view
        returns (bool success)
    {
        require(signature.length == SIGNATURE_LENGTH, "incorrectly sized signature");

        G2Point memory sig = decodeG2Point(signature);
        G2Point memory messageOnCurve = hashToCurve(message);

        return _verify(publicKey, messageOnCurve, sig);
    }

    function decodeG1Point(bytes memory encoded) external view returns (G1Point memory) {
        require(encoded.length == PUBLIC_KEY_LENGTH, "incorrectly sized publice key");
        uint256 aa = sliceToUint(encoded, 0, 16);
        uint256 ab = sliceToUint(encoded, 16, 48);
        uint256 ba = sliceToUint(encoded, 48, 64);
        uint256 bb = sliceToUint(encoded, 64, 96);
        return G1Point(Fp(aa, ab), Fp(ba, bb));
    }

    function g1Add(G1Point memory a, G1Point memory b) external view returns (G1Point memory c) {
        return _g1Add(a, b);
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

    function convertSliceToFp(bytes memory data, uint256 start, uint256 end) private view returns (Fp memory) {
        bytes memory fieldElement = reduceModulo(data, start, end);
        uint256 a = sliceToUint(fieldElement, 0, 16);
        uint256 b = sliceToUint(fieldElement, 16, 48);
        return Fp(a, b);
    }

    function hashToField(bytes32 message) public view returns (Fp2[2] memory result) {
        bytes memory some_bytes = expandMessage(message);
        result[0] = Fp2(convertSliceToFp(some_bytes, 0, 64), convertSliceToFp(some_bytes, 64, 128));
        result[1] = Fp2(convertSliceToFp(some_bytes, 128, 192), convertSliceToFp(some_bytes, 192, 256));
    }

    function hashToCurve(bytes32 message) public view returns (G2Point memory) {
        Fp2[2] memory messageElementsInField = hashToField(message);
        G2Point memory firstPoint = _mapToG2(messageElementsInField[0]);
        G2Point memory secondPoint = _mapToG2(messageElementsInField[1]);
        return _g2Add(firstPoint, secondPoint);
    }

    function decodeG2Point(bytes memory encoded) public view returns (G2Point memory) {
        require(encoded.length == SIGNATURE_LENGTH, "incorrectly sized signature");
        uint256 xaa = sliceToUint(encoded, 48, 64);
        uint256 xab = sliceToUint(encoded, 64, 96);
        uint256 xba = sliceToUint(encoded, 0, 16);
        uint256 xbb = sliceToUint(encoded, 16, 48);
        uint256 yaa = sliceToUint(encoded, 144, 160);
        uint256 yab = sliceToUint(encoded, 160, 192);
        uint256 yba = sliceToUint(encoded, 96, 112);
        uint256 ybb = sliceToUint(encoded, 112, 144);

        return G2Point(Fp2(Fp(xaa, xab), Fp(xba, xbb)), Fp2(Fp(yaa, yab), Fp(yba, ybb)));
    }

    function _g1Add(G1Point memory a, G1Point memory b) internal view returns (G1Point memory) {
        uint256[8] memory input;
        input[0] = a.X.a;
        input[1] = a.X.b;
        input[2] = a.Y.a;
        input[3] = a.Y.b;
        input[4] = b.X.a;
        input[5] = b.X.b;
        input[6] = b.Y.a;
        input[7] = b.Y.b;

        uint256[4] memory output;

        bool success;
        assembly {
            success := staticcall(sub(gas(), 2000), G1_ADD, input, 256, output, 128)
            switch success
            case 0 { invalid() }
        }
        require(success, "call to bls12381G1Add precompile failed");

        return G1Point(Fp(output[0], output[1]), Fp(output[2], output[3]));
    }

    function _g2Add(G2Point memory a, G2Point memory b) internal view returns (G2Point memory) {
        uint256[16] memory input;
        input[0] = a.X.a.a;
        input[1] = a.X.a.b;
        input[2] = a.X.b.a;
        input[3] = a.X.b.b;
        input[4] = a.Y.a.a;
        input[5] = a.Y.a.b;
        input[6] = a.Y.b.a;
        input[7] = a.Y.b.b;

        input[8] = b.X.a.a;
        input[9] = b.X.a.b;
        input[10] = b.X.b.a;
        input[11] = b.X.b.b;
        input[12] = b.Y.a.a;
        input[13] = b.Y.a.b;
        input[14] = b.Y.b.a;
        input[15] = b.Y.b.b;

        uint256[8] memory output;

        bool success;
        assembly {
            success := staticcall(sub(gas(), 2000), G2_ADD, input, 512, output, 256)
            // Use "invalid" to make gas estimation work
            switch success
            case 0 { invalid() }
        }
        require(success, "call to bls12381G2Add precompile failed");

        return G2Point(
            Fp2(Fp(output[0], output[1]), Fp(output[2], output[3])),
            Fp2(Fp(output[4], output[5]), Fp(output[6], output[7]))
        );
    }

    function _mapToG2(Fp2 memory fieldElement) private view returns (G2Point memory) {
        uint256[4] memory input;
        input[0] = fieldElement.a.a;
        input[1] = fieldElement.a.b;
        input[2] = fieldElement.b.a;
        input[3] = fieldElement.b.b;

        uint256[8] memory output;

        bool success;
        assembly {
            success := staticcall(sub(gas(), 2000), MAP_TO_G2, input, 128, output, 256)
            // Use "invalid" to make gas estimation work
            switch success
            case 0 { invalid() }
        }
        require(success, "call to bls12381MapG2 precompile failed");

        return G2Point(
            Fp2(Fp(output[0], output[1]), Fp(output[2], output[3])),
            Fp2(Fp(output[4], output[5]), Fp(output[6], output[7]))
        );
    }

    function _verify(G1Point memory publicKey, G2Point memory messageOnCurve, G2Point memory signature)
        internal
        view
        returns (bool)
    {
        uint256[24] memory input;

        input[0] = publicKey.X.a;
        input[1] = publicKey.X.b;
        input[2] = publicKey.Y.a;
        input[3] = publicKey.Y.b;

        input[4] = messageOnCurve.X.a.a;
        input[5] = messageOnCurve.X.a.b;
        input[6] = messageOnCurve.X.b.a;
        input[7] = messageOnCurve.X.b.b;
        input[8] = messageOnCurve.Y.a.a;
        input[9] = messageOnCurve.Y.a.b;
        input[10] = messageOnCurve.Y.b.a;
        input[11] = messageOnCurve.Y.b.b;

        // NOTE: this constant is -P1, where P1 is the generator of the group G1.
        input[12] = 31827880280837800241567138048534752271;
        input[13] = 88385725958748408079899006800036250932223001591707578097800747617502997169851;
        input[14] = 22997279242622214937712647648895181298;
        input[15] = 46816884707101390882112958134453447585552332943769894357249934112654335001290;

        input[16] = signature.X.a.a;
        input[17] = signature.X.a.b;
        input[18] = signature.X.b.a;
        input[19] = signature.X.b.b;
        input[20] = signature.Y.a.a;
        input[21] = signature.Y.a.b;
        input[22] = signature.Y.b.a;
        input[23] = signature.Y.b.b;

        uint256[1] memory output;

        bool success;
        assembly {
            success := staticcall(sub(gas(), 2000), PAIRING, input, 768, output, 32)
            // Use "invalid" to make gas estimation work
            switch success
            case 0 { invalid() }
        }
        require(success, "call to pairing precompile failed");

        return output[0] == 1;
    }
}
