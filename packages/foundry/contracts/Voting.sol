// SPDX-License-Identifier: MIT

pragma solidity ^0.8.19;

import { IERC20 } from "../lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import { console } from "../lib/forge-std/src/console.sol";
// Good luck!

contract Voting {
    error Voting__AlreadyVoted();
    error Voting__VoterNotVoted();
    error Voting__InsufficientTokens();
    error Voting_VotingPeriodEnded();
    error Voting__OnlyTokenAddress();
    error Voting__VotingPeriodNotEnded();

    event VoteCasted(address voter, bool vote, uint256 weight);
    event VotesRemoved(address voter, uint256 weight);

    enum VoteType {
        ABSENT,
        FOR,
        AGAINST
    }

    IERC20 private token;
    uint256 immutable i_votingPeriod;
    uint256 public votesFor;
    uint256 public votesAgainst;
    uint256 public s_lastTimestamp;

    mapping(address => bool) public hasVoted;
    mapping(address => VoteType) public votes;

    constructor(address tokenAddress, uint256 votingPeriod) {
        token = IERC20(tokenAddress);
        i_votingPeriod = votingPeriod;
        s_lastTimestamp = block.timestamp;
    }

    modifier votingPeriodEnded() {
        if ((block.timestamp - s_lastTimestamp) > i_votingPeriod) {
            revert Voting_VotingPeriodEnded();
        }
        _;
    }

    modifier checkTokenBalance() {
        if (token.balanceOf(msg.sender) == 0) {
            revert Voting__InsufficientTokens();
        }
        _;
    }

    modifier checkVoted() {
        if (hasVoted[msg.sender] == true) {
            revert Voting__AlreadyVoted();
        }
        _;
    }

    function vote(bool forOrAgainst) external checkTokenBalance votingPeriodEnded checkVoted {
        uint256 tokenBalance = token.balanceOf(msg.sender);
        if (forOrAgainst) {
            votesFor += token.balanceOf(msg.sender);
            votes[msg.sender] = VoteType.FOR;
        } else {
            votesAgainst += token.balanceOf(msg.sender);
            votes[msg.sender] = VoteType.AGAINST;
        }
        hasVoted[msg.sender] = true;

        emit VoteCasted(msg.sender, forOrAgainst, tokenBalance);
    }

    function getResult() external view returns (bool) {
        if ((block.timestamp - s_lastTimestamp) <= i_votingPeriod) {
            revert Voting__VotingPeriodNotEnded();
        }
        return votesFor > votesAgainst;
    }

    modifier onlyTokenAddress() {
        if (msg.sender != address(token)) {
            revert Voting__OnlyTokenAddress();
        }
        _;
    }

    function removeVotes(address voter) external onlyTokenAddress {
        uint256 tokenBalance = token.balanceOf(voter);
        if (votes[voter] == VoteType.FOR) {
            console.log("before", votesFor);
            votesFor -= tokenBalance;
            console.log("after", votesFor);
        } else if (votes[voter] == VoteType.AGAINST) {
            votesAgainst -= tokenBalance;
        }
        hasVoted[voter] = false;
        votes[voter] = VoteType.ABSENT;
        emit VotesRemoved(voter, tokenBalance);
    }
}
