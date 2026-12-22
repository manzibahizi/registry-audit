// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// @title File anchor registry (audited version)
/// @author manzibahizi
/// @notice Approved issuers anchor a file hash and IPFS CID
contract RegistryFixed {
    struct Record { string cid; bytes32 fileHash; address owner; uint64 time; bool revoked; }

    /// @notice All records, by id
    Record[] public records;
    /// @notice Account that manages issuers
    address public immutable admin;
    /// @notice Accounts allowed to anchor
    mapping(address account => bool allowed) public isIssuer;
    /// @notice True once a file hash has been anchored
    mapping(bytes32 fileHash => bool used) public anchored;

    /// @notice A record was created
    /// @param id Record id
    /// @param cid IPFS CID
    /// @param fileHash SHA-256 of the file
    /// @param owner Issuer
    event Anchored(uint256 indexed id, string cid, bytes32 indexed fileHash, address indexed owner);
    /// @notice A record was revoked
    /// @param id Record id
    /// @param by Caller
    event Revoked(uint256 indexed id, address indexed by);
    /// @notice An issuer was added or removed
    /// @param account Issuer
    /// @param allowed New permission
    event IssuerSet(address indexed account, bool indexed allowed);

    error NotAuthorised();
    error ZeroAddress();
    error ZeroHash();
    error BadCid();
    error AlreadyAnchored();
    error AlreadyRevoked();

    /// @notice The deployer is admin and first issuer
    constructor() {
        admin = msg.sender;
        isIssuer[msg.sender] = true;
        emit IssuerSet(msg.sender, true);
    }

    /// @notice Add or remove an issuer (admin only)
    /// @param account Issuer address
    /// @param allowed True to add, false to remove
    function setIssuer(address account, bool allowed) external {
        if (msg.sender != admin) revert NotAuthorised();
        if (account == address(0)) revert ZeroAddress();
        isIssuer[account] = allowed;
        emit IssuerSet(account, allowed);
    }

    /// @notice Anchor a file
    /// @param cid IPFS CID, 1 to 100 bytes
    /// @param fileHash SHA-256 of the file
    /// @return id New record id
    function anchor(string calldata cid, bytes32 fileHash) external returns (uint256 id) {
        if (!isIssuer[msg.sender]) revert NotAuthorised();
        if (fileHash == bytes32(0)) revert ZeroHash();
        if (bytes(cid).length == 0 || bytes(cid).length > 100) revert BadCid();
        if (anchored[fileHash]) revert AlreadyAnchored();
        anchored[fileHash] = true;
        id = records.length;
        records.push(Record(cid, fileHash, msg.sender, uint64(block.timestamp), false));
        emit Anchored(id, cid, fileHash, msg.sender);
    }

    /// @notice Mark a record as revoked (admin, or its issuer while approved)
    /// @param id Record id
    function revoke(uint256 id) external {
        Record storage r = records[id];
        if (msg.sender != admin && (msg.sender != r.owner || !isIssuer[msg.sender])) revert NotAuthorised();
        if (r.revoked) revert AlreadyRevoked();
        r.revoked = true;
        emit Revoked(id, msg.sender);
    }
}
