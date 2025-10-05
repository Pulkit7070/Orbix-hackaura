// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/Pausable.sol";

/**
 * @title PaymentProcessor
 * @dev Handles payroll, VAT refunds, and bulk payments on Polygon network
 */
contract PaymentProcessor is Ownable, ReentrancyGuard, Pausable {
    // Errors
    error InsufficientBalance();
    error InvalidAmount();
    error PaymentNotFound();
    error AlreadyProcessed();
    error UnauthorizedAccess();
    error ArrayLengthMismatch();

    // Enums
    enum PaymentStatus {
        Pending,
        Completed,
        Failed
    }
    enum PaymentType {
        Payroll,
        VATRefund,
        Bulk
    }

    // Structs
    struct PaymentRecord {
        uint256 id;
        address from;
        address to;
        uint256 amount;
        string currency;
        PaymentType paymentType;
        string employeeId;
        uint256 timestamp;
        PaymentStatus status;
        string transactionHash;
    }

    struct BulkPayment {
        uint256 id;
        address from;
        address[] recipients;
        uint256[] amounts;
        string currency;
        uint256 totalAmount;
        uint256 timestamp;
        PaymentStatus status;
    }

    // State variables
    uint256 public paymentCounter;
    uint256 public bulkCounter;

    mapping(uint256 => PaymentRecord) public payments;
    mapping(uint256 => BulkPayment) public bulkPayments;
    mapping(address => bool) public authorizedAccounts;
    mapping(address => uint256[]) public userPayments; // User => Payment IDs
    mapping(address => uint256[]) public userBulkPayments; // User => Bulk Payment IDs

    // Events
    event PaymentProcessed(
        uint256 indexed paymentId,
        address indexed from,
        address indexed to,
        uint256 amount,
        string currency,
        PaymentType paymentType
    );

    event BulkPaymentProcessed(
        uint256 indexed bulkId,
        address indexed from,
        uint256 totalRecipients,
        uint256 totalAmount,
        string currency
    );

    event AuthorizedAccountAdded(address indexed account);
    event AuthorizedAccountRemoved(address indexed account);

    // Modifiers
    modifier onlyAuthorized() {
        if (!authorizedAccounts[msg.sender] && msg.sender != owner()) {
            revert UnauthorizedAccess();
        }
        _;
    }

    modifier validAmount(uint256 amount) {
        if (amount == 0) revert InvalidAmount();
        _;
    }

    constructor() {
        authorizedAccounts[msg.sender] = true;
        paymentCounter = 0;
        bulkCounter = 0;
    }

    /**
     * @dev Process a single payment (Native token - MATIC)
     */
    function processPayment(
        address to,
        string memory currency,
        PaymentType paymentType,
        string memory employeeId
    ) external payable nonReentrant whenNotPaused validAmount(msg.value) {
        _processPayment(
            msg.sender,
            to,
            msg.value,
            currency,
            paymentType,
            employeeId
        );

        // Transfer MATIC
        (bool success, ) = payable(to).call{value: msg.value}("");
        require(success, "Transfer failed");
    }

    /**
     * @dev Process a single payment (ERC20 token)
     */
    function processTokenPayment(
        address tokenAddress,
        address to,
        uint256 amount,
        string memory currency,
        PaymentType paymentType,
        string memory employeeId
    ) external nonReentrant whenNotPaused validAmount(amount) {
        IERC20 token = IERC20(tokenAddress);

        // Check allowance and balance
        require(
            token.allowance(msg.sender, address(this)) >= amount,
            "Insufficient allowance"
        );
        require(token.balanceOf(msg.sender) >= amount, "Insufficient balance");

        _processPayment(
            msg.sender,
            to,
            amount,
            currency,
            paymentType,
            employeeId
        );

        // Transfer tokens
        require(
            token.transferFrom(msg.sender, to, amount),
            "Token transfer failed"
        );
    }

    /**
     * @dev Process bulk payments (Native token - MATIC)
     */
    function processBulkPayment(
        address[] memory recipients,
        uint256[] memory amounts,
        string memory currency
    ) external payable nonReentrant whenNotPaused {
        if (recipients.length != amounts.length) revert ArrayLengthMismatch();
        if (recipients.length == 0) revert InvalidAmount();

        uint256 totalAmount = 0;
        for (uint256 i = 0; i < amounts.length; i++) {
            if (amounts[i] == 0) revert InvalidAmount();
            totalAmount += amounts[i];
        }

        require(msg.value == totalAmount, "Incorrect total amount sent");

        bulkCounter++;
        uint256 bulkId = bulkCounter;

        // Store bulk payment record
        BulkPayment storage bulkPayment = bulkPayments[bulkId];
        bulkPayment.id = bulkId;
        bulkPayment.from = msg.sender;
        bulkPayment.recipients = recipients;
        bulkPayment.amounts = amounts;
        bulkPayment.currency = currency;
        bulkPayment.totalAmount = totalAmount;
        bulkPayment.timestamp = block.timestamp;
        bulkPayment.status = PaymentStatus.Pending;

        // Process each payment
        for (uint256 i = 0; i < recipients.length; i++) {
            (bool success, ) = payable(recipients[i]).call{value: amounts[i]}(
                ""
            );
            require(success, "Transfer failed");
        }

        bulkPayment.status = PaymentStatus.Completed;
        userBulkPayments[msg.sender].push(bulkId);

        emit BulkPaymentProcessed(
            bulkId,
            msg.sender,
            recipients.length,
            totalAmount,
            currency
        );
    }

    /**
     * @dev Process bulk payments (ERC20 token)
     */
    function processBulkTokenPayment(
        address tokenAddress,
        address[] memory recipients,
        uint256[] memory amounts,
        string memory currency
    ) external nonReentrant whenNotPaused {
        if (recipients.length != amounts.length) revert ArrayLengthMismatch();
        if (recipients.length == 0) revert InvalidAmount();

        IERC20 token = IERC20(tokenAddress);
        uint256 totalAmount = 0;

        for (uint256 i = 0; i < amounts.length; i++) {
            if (amounts[i] == 0) revert InvalidAmount();
            totalAmount += amounts[i];
        }

        require(
            token.allowance(msg.sender, address(this)) >= totalAmount,
            "Insufficient allowance"
        );
        require(
            token.balanceOf(msg.sender) >= totalAmount,
            "Insufficient balance"
        );

        bulkCounter++;
        uint256 bulkId = bulkCounter;

        // Store bulk payment record
        BulkPayment storage bulkPayment = bulkPayments[bulkId];
        bulkPayment.id = bulkId;
        bulkPayment.from = msg.sender;
        bulkPayment.recipients = recipients;
        bulkPayment.amounts = amounts;
        bulkPayment.currency = currency;
        bulkPayment.totalAmount = totalAmount;
        bulkPayment.timestamp = block.timestamp;
        bulkPayment.status = PaymentStatus.Pending;

        // Process each payment
        for (uint256 i = 0; i < recipients.length; i++) {
            require(
                token.transferFrom(msg.sender, recipients[i], amounts[i]),
                "Token transfer failed"
            );
        }

        bulkPayment.status = PaymentStatus.Completed;
        userBulkPayments[msg.sender].push(bulkId);

        emit BulkPaymentProcessed(
            bulkId,
            msg.sender,
            recipients.length,
            totalAmount,
            currency
        );
    }

    /**
     * @dev Internal function to process payment record
     */
    function _processPayment(
        address from,
        address to,
        uint256 amount,
        string memory currency,
        PaymentType paymentType,
        string memory employeeId
    ) internal {
        paymentCounter++;
        uint256 paymentId = paymentCounter;

        PaymentRecord storage payment = payments[paymentId];
        payment.id = paymentId;
        payment.from = from;
        payment.to = to;
        payment.amount = amount;
        payment.currency = currency;
        payment.paymentType = paymentType;
        payment.employeeId = employeeId;
        payment.timestamp = block.timestamp;
        payment.status = PaymentStatus.Completed;
        payment.transactionHash = "";

        userPayments[from].push(paymentId);
        userPayments[to].push(paymentId);

        emit PaymentProcessed(
            paymentId,
            from,
            to,
            amount,
            currency,
            paymentType
        );
    }

    /**
     * @dev Get payment history for an account
     */
    function getPaymentHistory(
        address account
    ) external view returns (uint256[] memory) {
        return userPayments[account];
    }

    /**
     * @dev Get bulk payment history for an account
     */
    function getBulkPaymentHistory(
        address account
    ) external view returns (uint256[] memory) {
        return userBulkPayments[account];
    }

    /**
     * @dev Get payment details by ID
     */
    function getPayment(
        uint256 paymentId
    ) external view returns (PaymentRecord memory) {
        return payments[paymentId];
    }

    /**
     * @dev Get bulk payment details by ID
     */
    function getBulkPayment(
        uint256 bulkId
    ) external view returns (BulkPayment memory) {
        return bulkPayments[bulkId];
    }

    /**
     * @dev Add authorized account
     */
    function addAuthorizedAccount(address account) external onlyOwner {
        authorizedAccounts[account] = true;
        emit AuthorizedAccountAdded(account);
    }

    /**
     * @dev Remove authorized account
     */
    function removeAuthorizedAccount(address account) external onlyOwner {
        authorizedAccounts[account] = false;
        emit AuthorizedAccountRemoved(account);
    }

    /**
     * @dev Pause contract
     */
    function pause() external onlyOwner {
        _pause();
    }

    /**
     * @dev Unpause contract
     */
    function unpause() external onlyOwner {
        _unpause();
    }

    /**
     * @dev Emergency withdrawal (only owner)
     */
    function emergencyWithdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        if (balance > 0) {
            (bool success, ) = payable(owner()).call{value: balance}("");
            require(success, "Emergency withdrawal failed");
        }
    }

    /**
     * @dev Emergency token withdrawal (only owner)
     */
    function emergencyTokenWithdraw(address tokenAddress) external onlyOwner {
        IERC20 token = IERC20(tokenAddress);
        uint256 balance = token.balanceOf(address(this));
        if (balance > 0) {
            require(
                token.transfer(owner(), balance),
                "Emergency token withdrawal failed"
            );
        }
    }

    // Fallback function to receive MATIC
    receive() external payable {}
}
