# StrideMint

**StrideMint** is a blockchain-based fitness challenge platform that allows users to join fitness challenges, track their progress, and earn token rewards for achieving their goals. By leveraging smart contracts, StrideMint ensures transparency, fairness, and automation in reward distribution.

## Overview

StrideMint enables challenge creators to set goals, start and end times, and reward amounts for fitness competitions. Participants can join active challenges, submit their progress (such as steps taken or calories burned), and claim rewards when they meet or exceed the goal after the challenge ends.

## Features

* **Create Challenges**: Set a fitness goal, start date, and end date.
* **Join Challenges**: Enter competitions before they start or while they are running.
* **Submit Progress**: Record personal achievements during the challenge period.
* **Claim Rewards**: Automatically receive token rewards for meeting challenge goals.
* **Transparent Rules**: Smart contract logic enforces fair participation and payouts.

## Data Structures

* **total-challenges**: Tracks the number of challenges created.
* **reward-token**: Address of the reward token contract.
* **reward-amount**: The amount of tokens awarded to each successful participant.
* **challenges**: Stores challenge details including creator, goal, times, participants, and completed users.
* **user-progress**: Tracks each participant’s recorded progress for each challenge.

## Functions

### Public Functions

* **create-challenge(goal, start-time, end-time)**
  Creates a new challenge and registers the creator as the first participant.

* **join-challenge(challenge-id)**
  Allows a user to join a challenge if it is active and they have not already joined.

* **submit-progress(challenge-id, progress)**
  Records the user’s progress toward the challenge goal.

* **claim-reward(challenge-id)**
  Awards tokens to users who have met or exceeded the goal after the challenge ends.

### Private Functions

* **contains?(list, user)**
  Helper function that checks if a user is part of a participant list.

## Error Codes

* **ERR\_NOT\_STARTED (u1)**: The challenge has not started yet.
* **ERR\_ENDED (u2)**: The challenge has already ended.
* **ERR\_ALREADY\_JOINED (u3)**: The user has already joined the challenge.
* **ERR\_NOT\_PARTICIPANT (u4)**: The user is not part of the challenge.
* **ERR\_GOAL\_NOT\_MET (u5)**: The user's recorded progress is below the goal.

## Reward Distribution

Rewards are transferred by calling the `transfer` function on the configured reward token contract when a participant successfully claims their reward.

## Security Considerations

* Participants can only submit progress for challenges they have joined.
* Rewards are only claimable after the challenge ends and the goal is met.
* Challenge parameters cannot be altered after creation.