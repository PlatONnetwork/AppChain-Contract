pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @dev Interface of IChildERC20
 */
interface IChildToken is IERC20 {
    /**
     * @notice Mints an amount of tokens to a particular address
     * @param account Account of the user to mint the tokens to
     * @param amount Amount of tokens to mint to the account
     * @return bool Returns true if function call is successful
     */
    function mint(address account, uint256 amount) external returns (bool);
    function minterAllowance(address minter) external view returns (uint256);

    /**
     * @notice Burns an amount of tokens from a particular address
     * @param account Account of the user to burn the tokens from
     * @param amount Amount of tokens to burn from the account
     * @return bool Returns true if function call is successful
     */
    function burnFrom(address account, uint256 amount) external returns (bool);
}
