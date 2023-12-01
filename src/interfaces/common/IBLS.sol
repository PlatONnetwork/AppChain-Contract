pragma solidity ^0.8.20;

interface IBLS {
    // Fp is a field element with the high-order part stored in `a`.
    struct Fp {
        uint256 a;
        uint256 b;
    }

    // Fp2 is an extension field element with the coefficient of the
    // quadratic non-residue stored in `b`, i.e. p = a + i * b
    struct Fp2 {
        Fp a;
        Fp b;
    }

    // G1Point represents a point on BLS12-381 over Fp with coordinates (X,Y);
    struct G1Point {
        Fp X;
        Fp Y;
    }

    // G2Point represents a point on BLS12-381 over Fp2 with coordinates (X,Y);
    struct G2Point {
        Fp2 X;
        Fp2 Y;
    }

    function verify(G1Point memory pubkey, bytes32 message, bytes memory signature)
        external
        view
        returns (bool success);

    function decodeG1Point(bytes memory a) external view returns (G1Point memory g);

    function g1Add(G1Point memory a, G1Point memory b) external view returns (G1Point memory c);
}
