# SpinFi

## Overview

SpinFi is a decentralized lottery smart contract that enables fair and transparent lottery creation, ticket purchases, winner selection, refunds, and multi tier prize distributions. It supports multiple simultaneous lotteries, enforces strict ticket purchase limits, guarantees prize pool integrity, and ensures tamper resistant randomness through block data. The contract also provides detailed participant tracking, ticket ownership records, and full life cycle management from creation to closure.

## Key Features

* Create custom lotteries with configurable ticket price, maximum tickets, and duration.
* Enforce per user and per transaction ticket limits.
* Automatic prize pool accumulation based on ticket purchases.
* Secure and deterministic winner selection after lottery expiration.
* Full ticket ownership tracking with individual ticket IDs.
* Refund mechanism for cancelled lotteries where no winner is drawn.
* State controlled flow including active, ended, and drawn stages.
* Optional participant lists and user ticket indexing.
* Administrative controls for managing lotteries and updating contract admin.

## Contract Components

### Error Constants

Defines standardized error codes covering invalid ticket prices, sold out lotteries, unauthorized calls, insufficient funds, invalid parameters, excessive ticket counts, missing tickets, premature draw attempts, and unavailable refunds.

### Core Constants

* **MAX-TICKETS-PER-USER:** Hard cap preventing excessive accumulation by one participant.
* **LOTTERY-ACTIVE, LOTTERY-ENDED, LOTTERY-DRAWN:** Lifecycle states.
* **MIN-DURATION, MAX-DURATION:** Protects from unreasonably short or long lotteries.

### Data Variables

* **lottery-counter:** Tracks total lotteries created.
* **admin:** Stores address authorized to update administrative roles.

### Data Maps

* **lotteries:** Stores lottery metadata including creator, price, max supply, tickets sold, end block, status, prize pool, created block, and optional winner.
* **tickets:** Records each numbered ticket with owner and purchase time.
* **user-tickets:** Tracks how many tickets a user bought along with a capped list of ticket numbers.
* **lottery-participants:** Maintains a list of unique participants for each lottery.

### Primary Functions

#### Lottery Creation

**create-lottery** initializes a new lottery with validated parameters, sets end block height, and allocates storage for tracking all future ticket operations.

#### Ticket Purchase

**buy-tickets** allows participants to purchase one or more tickets while enforcing transaction limits, per user caps, available ticket supply, and sufficient STX balance. It stores individual ticket records, updates user ticket lists, and increases the total prize pool.

Ticket numbers are deterministically generated from the current supply, ensuring uniqueness and sequential ordering.

#### Winner Draw

**draw-winner** can only be executed after the lottery expires. It verifies the lottery is active and has at least one ticket sold. It derives a deterministic pseudo random seed from block data and sold ticket count, selects the winning ticket number, retrieves the associated owner, transfers the full prize pool to the winner, and updates the lottery status.

#### Early Termination

**end-lottery** lets the creator end the lottery before natural expiry. It freezes ticket sales and enables refunds if no winner has been selected.

#### Refunds

**claim-refund** allows users to claim refunds for cancelled lotteries. Refunds equal ticket count multiplied by the original ticket price. User ticket records are removed after successful refund.

### Read Only Functions

* **get-lottery:** Retrieve full metadata for any lottery.
* **get-ticket:** Fetch owner and purchase data for a specific ticket.
* **get-user-tickets:** View ticket count and numbers for any user in any lottery.
* **get-lottery-count:** Return total number of created lotteries.
* **is-lottery-active:** Check if a lottery is running and has not expired.
* **can-draw-winner:** Determine eligibility for selecting a winner.
* **get-lottery-stats:** View remaining tickets, time left, prize pool size, and total sold tickets.
* **get-admin:** Retrieve current admin address.

### Administrative Operations

* **set-admin:** Allows admin to transfer administrative privileges to a new principal.

## Summary

SpinFi offers a secure and fully on chain lottery mechanism with controlled ticket issuance, enforced fairness rules, tamper resistant winner selection, refund handling, and detailed participant tracking. It supports multiple concurrent lotteries, transparent prize pools, and strict validation across all user interactions to ensure fair play and verifiable outcomes for every participant.
