
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract MultiSig {
    // =====================================
    // STATE VARIABLES
    // =====================================

    address[] public owners;

    mapping(address => bool) public isOwner;

    uint256 public requiredConfirmations;

    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        bool executed;
        uint256 numConfirmations;
    }

    Transaction[] public transactions;

    mapping(uint256 => mapping(address => bool))
        public isConfirmed;

    // =====================================
    // EVENTS
    // =====================================

    event TransactionSubmitted(
        uint256 indexed txIndex,
        address indexed owner,
        address indexed to,
        uint256 value,
        bytes data
    );

    event TransactionConfirmed(
        uint256 indexed txIndex,
        address indexed owner
    );

    event ConfirmationRevoked(
        uint256 indexed txIndex,
        address indexed owner
    );

    event TransactionExecuted(
        uint256 indexed txIndex
    );

    // =====================================
    // MODIFIERS
    // =====================================

    modifier onlyOwner() {
        require(isOwner[msg.sender], "Not an owner");
        _;
    }

    modifier transactionExists(uint256 txIndex) {
        require(
            txIndex < transactions.length,
            "Transaction does not exist"
        );
        _;
    }

    modifier notExecuted(uint256 txIndex) {
        require(
            !transactions[txIndex].executed,
            "Transaction already executed"
        );
        _;
    }

    // =====================================
    // CONSTRUCTOR
    // =====================================

    constructor(
        address[] memory _owners,
        uint256 _requiredConfirmations
    ) {
        require(_owners.length > 0, "Owners required");

        require(
            _requiredConfirmations > 0 &&
            _requiredConfirmations <= _owners.length,
            "Invalid confirmation requirement"
        );

        for (uint256 i = 0; i < _owners.length; i++) {
            address owner = _owners[i];

            require(owner != address(0), "Invalid owner");
            require(!isOwner[owner], "Duplicate owner");

            isOwner[owner] = true;
            owners.push(owner);
        }

        requiredConfirmations = _requiredConfirmations;
    }

    // =====================================
    // SUBMIT TRANSACTION
    // =====================================

    function submitTransaction(
        address to,
        uint256 value,
        bytes memory data
    ) external onlyOwner {
        require(to != address(0), "Invalid recipient");

        uint256 txIndex = transactions.length;

        transactions.push(
            Transaction({
                to: to,
                value: value,
                data: data,
                executed: false,
                numConfirmations: 0
            })
        );

        emit TransactionSubmitted(
            txIndex,
            msg.sender,
            to,
            value,
            data
        );
    }

    // =====================================
    // CONFIRM TRANSACTION
    // =====================================

    function confirmTransaction(
        uint256 txIndex
    )
        external
        onlyOwner
        transactionExists(txIndex)
        notExecuted(txIndex)
    {
        require(
            !isConfirmed[txIndex][msg.sender],
            "Already confirmed"
        );

        isConfirmed[txIndex][msg.sender] = true;

        transactions[txIndex].numConfirmations++;

        emit TransactionConfirmed(txIndex, msg.sender);
    }

    // =====================================
    // REVOKE CONFIRMATION
    // =====================================

    function revokeConfirmation(
        uint256 txIndex
    )
        external
        onlyOwner
        transactionExists(txIndex)
        notExecuted(txIndex)
    {
        require(
            isConfirmed[txIndex][msg.sender],
            "Not confirmed"
        );

        isConfirmed[txIndex][msg.sender] = false;

        transactions[txIndex].numConfirmations--;

        emit ConfirmationRevoked(txIndex, msg.sender);
    }

    // =====================================
    // EXECUTE TRANSACTION
    // =====================================

    function executeTransaction(
        uint256 txIndex
    )
        external
        onlyOwner
        transactionExists(txIndex)
        notExecuted(txIndex)
    {
        Transaction storage transaction = transactions[txIndex];

        require(
            transaction.numConfirmations >= requiredConfirmations,
            "Not enough confirmations"
        );

        transaction.executed = true;

        (bool success, ) = transaction.to.call{
            value: transaction.value
        }(transaction.data);

        require(success, "Transaction execution failed");

        emit TransactionExecuted(txIndex);
    }

    // =====================================
    // RECEIVE ETH
    // =====================================

    receive() external payable {}

    // =====================================
    // VIEW FUNCTIONS
    // =====================================

    function getOwners()
        external
        view
        returns (address[] memory)
    {
        return owners;
    }

    function getTransactionCount()
        external
        view
        returns (uint256)
    {
        return transactions.length;
    }

    function getTransaction(
        uint256 txIndex
    )
        external
        view
        transactionExists(txIndex)
        returns (Transaction memory)
    {
        return transactions[txIndex];
    }
}
