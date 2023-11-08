pragma solidity 0.8.19;

import "bls12/B12.sol";

contract BLS {
    using B12_381Lib for B12.Fp;
    using B12_381Lib for B12.PairingArg[];

    function verify(
        uint256[2] pubkey,
        uint256[4] message,
        uint256[4] signature
    ) external view returns (bool) {
        B12.Fp memory fp = B12.Fp(pubkey[0], pubkey[1]);
        B12.G1Point memory pk = fp.mapToG1();
        B12.Fp2 memory fp2 = B12.Fp(
            signature[0],
            signature[1],
            signature[2],
            signature[3]
        );
        B12.G2Point memory sig = fp2.mapToG2();
        B12.G2Point memory messageOnCurve = hashToCurve(message);

        B12.PairingArg[] memory pairs = new B12.PairingArg[](2);
        pairs[0] = B12.PairingArg(pk, messageOnCurve);
        pairs[1] = B12.PairingArg(B12_381Lib.negativeP1(), sig);

        success = pairs.pairing();
    }

    function expandMessage(bytes32 message) public pure returns (bytes memory) {
        bytes memory b0Input = new bytes(143);
        for (uint i = 0; i < 32; i++) {
            b0Input[i + 64] = message[i];
        }
        b0Input[96] = 0x01;
        for (uint i = 0; i < 44; i++) {
            b0Input[i + 99] = bytes(BLS_SIG_DST)[i];
        }

        bytes32 b0 = sha256(abi.encodePacked(b0Input));

        bytes memory output = new bytes(256);
        bytes32 chunk = sha256(
            abi.encodePacked(b0, bytes1(0x01), bytes(BLS_SIG_DST))
        );
        assembly {
            mstore(add(output, 0x20), chunk)
        }
        for (uint i = 2; i < 9; i++) {
            bytes32 input;
            assembly {
                input := xor(
                    b0,
                    mload(add(output, add(0x20, mul(0x20, sub(i, 2)))))
                )
            }
            chunk = sha256(
                abi.encodePacked(input, bytes1(uint8(i)), bytes(BLS_SIG_DST))
            );
            assembly {
                mstore(add(output, add(0x20, mul(0x20, sub(i, 1)))), chunk)
            }
        }

        return output;
    }

    function convertSliceToFp(
        bytes memory data,
        uint start,
        uint end
    ) private view returns (B12.Fp memory) {
        bytes memory fieldElement = reduceModulo(data, start, end);
        uint a = sliceToUint(fieldElement, 0, 16);
        uint b = sliceToUint(fieldElement, 16, 48);
        return B12.Fp(a, b);
    }

    function hashToField(
        bytes32 message
    ) public view returns (B12.Fp2[2] memory result) {
        bytes memory some_bytes = expandMessage(message);
        result[0] = B12.Fp2(
            convertSliceToFp(some_bytes, 0, 64),
            convertSliceToFp(some_bytes, 64, 128)
        );
        result[1] = B12.Fp2(
            convertSliceToFp(some_bytes, 128, 192),
            convertSliceToFp(some_bytes, 192, 256)
        );
    }

    function hashToCurve(
        bytes32 message
    ) public view returns (B12.G2Point memory) {
        B12.Fp2[2] memory messageElementsInField = hashToField(message);
        B12.G2Point memory firstPoint = messageElementsInField[0].mapToG2();
        B12.G2Point memory secondPoint = messageElementsInField[1].mapToG2();
        return firstPoint.g2Add(secondPoint);
    }
}
