// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract Registry {
    struct Record { string cid; bytes32 fileHash; address owner; uint256 time; }
    Record[] public records;
    event Anchored(uint256 indexed id, string cid, bytes32 fileHash, address owner);

    function anchor(string calldata cid, bytes32 fileHash) external returns (uint256 id) {
        id = records.length;
        records.push(Record(cid, fileHash, msg.sender, block.timestamp));
        emit Anchored(id, cid, fileHash, msg.sender);
    }
}
