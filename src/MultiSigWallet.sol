// Layout of Contract:
// version
// imports
// interfaces, libraries, contracts
// errors
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// internal & private view & pure functions
// external & public view & pure functions

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract MultiSigWallet {
    ////////////
    // Errors //
    ///////////
    error MultiSigWallet__NotOwner();
    error MultiSigWallet__OwnerRequired();
    error MultiSigWallet__InvalidAddress();
    error MultiSigWallet__AlreadyOwner();
    error MultiSigWallet__InvalidTransaction();
    error MultiSigWallet__TransactionAlreadyConfirmed();
    error MultiSigWallet__TransactionNotApproved();
    error MultiSigWallet__CallTransactionFailed();
    error MultiSigWallet__TransactionAlreadyExecuted();
    error MultiSigWallet__InsufficientBalance();

    ///////////////////////
    // Type Declarations //
    //////////////////////
    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        bool executed;
        uint numConfirmations;
    }

    /////////////////////
    // State Variables //
    ////////////////////
    uint256 public immutable i_numConfirmationsRequired;
    address[] public owners;
    mapping(address => bool) public isOwner;

    Transaction[] public transactions;
    mapping(uint => mapping(address => bool)) public isConfirmed;

    ////////////
    // Events //
    ///////////
    event SubmitTransaction(
        address indexed owner,
        uint indexed txIndex,
        address indexed to,
        uint value,
        bytes data
    );
    event ConfirmTransaction(address indexed owner, uint256 indexed txIndex);
    event ExecuteTransaction(address indexed owner, uint256 indexed txIndex);
    event Deposit(address indexed sender, uint256 amount);

    ///////////////
    // Modifiers //
    //////////////
    modifier onlyOwner() {
        if (!(isOwner[msg.sender])) {
            revert MultiSigWallet__NotOwner();
        }
        _;
    }

    ///////////////
    // Functions //
    //////////////
    /**
     * @notice Initializes the MultiSigWallet contract with a list of owners.
     * @dev Sets up the owners and the required number of confirmations for executing a transaction.
     *      The required confirmations are set to a simple majority (N/2 + 1).
     * @param _owners An array of addresses that will be designated as owners.
     *
     * Requirements:
     * - The `_owners` array must contain at least one address.
     * - Each owner must be a non-zero address.
     * - No duplicate owner addresses are allowed.
     */
    constructor(address[] memory _owners) {
        require(_owners.length > 0, MultiSigWallet__OwnerRequired());

        for (uint i = 0; i < _owners.length; i++) {
            address owner = _owners[i];

            require(owner != address(0), MultiSigWallet__InvalidAddress());
            require(!isOwner[owner], MultiSigWallet__AlreadyOwner());

            isOwner[owner] = true;
            owners.push(owner); // assigned only once
        }
        i_numConfirmationsRequired = (_owners.length / 2) + 1;
    }

    /**
     * @notice Allows an owner to submit a new transaction proposal.
     * @dev Stores the transaction in the transactions array with zero confirmations initially.
     *      Emits a SubmitTransaction event for off-chain indexing.
     * @param _to The address of the recipient of the transaction.
     * @param _value The amount of ETH to be sent with the transaction.
     * @param _data Optional data to send (e.g., function call with arguments).
     */
    function submitTransaction(
        address _to,
        uint256 _value,
        bytes calldata _data
    ) external onlyOwner {
        Transaction memory transaction = Transaction(
            _to,
            _value,
            _data,
            false,
            0
        );
        transactions.push(transaction);
        emit SubmitTransaction(
            msg.sender,
            transactions.length - 1,
            _to,
            _value,
            _data
        );
    }

    /**
     * @notice Allows an owner to confirm a submitted transaction.
     * @dev Each owner can only confirm a transaction once.
     *      Increments the confirmation count and marks this owner as having confirmed.
     * @param transactionIdNumber The index of the transaction to confirm.
     *
     * Requirements:
     * - The transaction must exist.
     * - The caller must not have already confirmed the transaction.
     * - Only owners can call this function.
     *
     * Emits a {ConfirmTransaction} event.
     */
    function confirmTransaction(uint256 transactionIdNumber) public onlyOwner {
        require(
            transactions.length > 0 &&
                transactionIdNumber < transactions.length,
            MultiSigWallet__InvalidTransaction()
        );
        require(
            !isConfirmed[transactionIdNumber][msg.sender],
            MultiSigWallet__TransactionAlreadyConfirmed()
        );

        transactions[transactionIdNumber].numConfirmations++;
        isConfirmed[transactionIdNumber][msg.sender] = true;
        emit ConfirmTransaction(msg.sender, transactionIdNumber);
    }

    /**
     * @notice Executes a transaction after it has received enough confirmations.
     * @dev This function can only be called once per transaction and only by an owner.
     *      It performs a low-level call with the specified value and calldata.
     *      Includes a balance check to ensure the contract has enough ETH to execute the transaction.
     * @param transactionIdNumber The index of the transaction in the transactions array.
     *
     * Requirements:
     * - The transaction must exist.
     * - It must not have already been executed.
     * - It must have received the required number of confirmations.
     * - The contract must have sufficient balance to cover the transaction value.
     * - The low-level call must succeed.
     *
     * Emits an {ExecuteTransaction} event.
     */
    function executeTransaction(uint256 transactionIdNumber) public onlyOwner {
        require(
            transactions.length > 0 &&
                transactionIdNumber < transactions.length,
            MultiSigWallet__InvalidTransaction()
        );
        require(
            transactions[transactionIdNumber].numConfirmations >=
                i_numConfirmationsRequired,
            MultiSigWallet__TransactionNotApproved()
        );
        require(
            !transactions[transactionIdNumber].executed,
            MultiSigWallet__TransactionAlreadyExecuted()
        );

        Transaction storage txToExecution = transactions[transactionIdNumber];
        require(
            address(this).balance >= txToExecution.value,
            MultiSigWallet__InsufficientBalance()
        );
        txToExecution.executed = true;
        (bool success, ) = txToExecution.to.call{value: txToExecution.value}(
            txToExecution.data
        );
        require(success, MultiSigWallet__CallTransactionFailed());
        emit ExecuteTransaction(msg.sender, transactionIdNumber);
    }

    /////////////
    // Getters //
    ////////////
    /**
     * @notice Returns the transaction details for a given transaction ID.
     * @dev Useful for frontends or owners to inspect a transaction before confirming or executing.
     * @param transactionIdNumber The index of the transaction in the transactions array.
     * @return The Transaction struct containing full transaction data.
     *
     * Requirements:
     * - The transaction must exist.
     */
    function getTransaction(
        uint256 transactionIdNumber
    ) public view returns (Transaction memory) {
        require(
            transactions.length > 0 &&
                transactionIdNumber < transactions.length,
            MultiSigWallet__InvalidTransaction()
        );
        return transactions[transactionIdNumber];
    }

    /**
     * @notice Returns the current ETH balance held by the MultiSigWallet contract.
     * @dev Useful for owners or frontends to check the amount of ETH stored in the wallet.
     * @return The current balance (in wei) of the contract.
     */
    function getBalance() public view returns (uint256) {
        return address(this).balance;
    }

    /**
     * @notice Returns the list of current wallet owners.
     * @dev Useful for frontends or external contracts to view all authorized signers.
     * @return An array of addresses representing the wallet owners.
     */
    function getOwners() external view returns (address[] memory) {
        return owners;
    }
    /**
     * @notice Handles direct ETH transfers to the contract with no calldata.
     * @dev Emits a {Deposit} event for tracking incoming funds.
     * This function is triggered when the contract receives ETH via `.send()` or `.transfer()`.
     */
    receive() external payable {
        emit Deposit(msg.sender, msg.value);
    }

    /**
     * @notice Fallback function to handle unexpected function calls or calldata.
     * @dev Allows the contract to receive ETH even when calldata is non-empty.
     * This function is triggered when no other function matches the call.
     */
    fallback() external payable {}
}
