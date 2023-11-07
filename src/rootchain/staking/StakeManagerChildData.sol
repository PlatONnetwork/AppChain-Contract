pragma solidity 0.8.19;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title StakeManagerChildData
 * @notice Holds data to allow look-up between child chain manager contract address and child chain id.
 * Note that this is contract is designed to be included in StakeManager. It is upgradeable.
 */
abstract contract StakeManagerChildData {
    // Highest child chain id allocated thus far. Child chain id 0x00 is an invalid id.
    // slither-disable-next-line naming-convention
    uint256 internal _counter;
    // child chain id to child chain manager contract address.
    mapping(uint256 => address) internal _managers;
    // child chain manager contract address to child chain id.
    // slither-disable-next-line naming-convention
    mapping(address => uint256) internal _ids;
    // child chain id => child chain token
    mapping(uint256 => IERC20) internal _tokens;
    //
    mapping(address => bool) internal _tokenize;

    /**
     * @notice Register a child chain manager contract and allocate a child chain id.
     * @param manager Child chain manager contract address.
     * @return id Child chain id allocated for the child chain.
     */
    function _registerChild(address manager, address token) internal returns (uint256 id) {
        require(manager != address(0), "StakeManagerChildData: INVALID_ADDRESS");
        unchecked {
            id = ++_counter;
        }
        _managers[id] = manager;
        _ids[manager] = id;
        _tokens[id] = IERC20(token);
        _tokenize[token] = true;
    }

    /**
     * @notice Get the child chain manager contract that corresponds to a child chain id.
     * @param id Child chain id.
     * @return manager Child chain manager contract address.
     */
    function _managerOf(uint256 id) internal view returns (address manager) {
        manager = _managers[id];
        require(manager != address(0), "StakeManagerChildData: INVALID_ID");
    }

    /**
     * @notice Get the child chain id that corresponds to a child chain manager contract.
     * @param manager Child chain manager contract address.
     * @return id Child chain id.
     */
    function _idFor(address manager) internal view returns (uint256 id) {
        id = _ids[manager];
        require(id != 0, "StakeManagerChildData: INVALID_MANAGER");
    }

    function _tokenOf(uint256 id) internal view returns (IERC20 token) {
        token = _tokens[id];
        require(address(token) != address(0), "StakeManagerChildData: INVALID_ID");
    }

    function _tokenize(address token) internal view returns (bool) {
        return _tokenize[token];
    }

    // Storage gap
    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
