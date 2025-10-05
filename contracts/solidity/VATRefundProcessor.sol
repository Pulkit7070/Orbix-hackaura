// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/Pausable.sol";

/**
 * @title VATRefundProcessor
 * @dev Handles VAT refund claims and processing on Polygon network
 */
contract VATRefundProcessor is Ownable, ReentrancyGuard, Pausable {
    // Errors
    error InsufficientBalance();
    error InvalidAmount();
    error InvalidVATRate();
    error RefundNotFound();
    error UnauthorizedAccess();
    error RefundAlreadyProcessed();

    // Constants
    uint256 public constant DEFAULT_VAT_RATE = 20; // 20% VAT rate
    uint256 public constant MAX_VAT_RATE = 50; // Maximum 50% VAT rate

    // Enums
    enum RefundStatus {
        Pending,
        Approved,
        Rejected,
        Processed
    }

    // Structs
    struct VATRefund {
        uint256 id;
        address applicant;
        string vatRegNo;
        string receiptNo;
        uint256 billAmount;
        uint256 vatAmount;
        uint256 refundAmount;
        string currency;
        string documentHash; // IPFS hash of uploaded document
        uint256 timestamp;
        RefundStatus status;
        address processor;
        string transactionHash;
    }

    // State variables
    uint256 public refundCounter;
    uint256 public totalRefunded;

    mapping(uint256 => VATRefund) public refunds;
    mapping(address => bool) public authorizedProcessors;
    mapping(address => uint256[]) public applicantRefunds; // Applicant => Refund IDs
    mapping(string => bool) public usedReceiptNumbers; // Prevent duplicate receipts
    uint256[] public vatRates; // Different VAT rates by region

    // Events
    event VATRefundSubmitted(
        uint256 indexed refundId,
        address indexed applicant,
        uint256 vatAmount,
        uint256 refundAmount,
        string vatRegNo
    );

    event VATRefundProcessed(
        uint256 indexed refundId,
        address indexed applicant,
        uint256 refundAmount,
        address indexed processor,
        RefundStatus status
    );

    event ProcessorAdded(address indexed processor);
    event ProcessorRemoved(address indexed processor);
    event VATRateUpdated(uint256 newRate);

    // Modifiers
    modifier onlyAuthorizedProcessor() {
        if (!authorizedProcessors[msg.sender] && msg.sender != owner()) {
            revert UnauthorizedAccess();
        }
        _;
    }

    modifier validAmount(uint256 amount) {
        if (amount == 0) revert InvalidAmount();
        _;
    }

    modifier validVATRate(uint256 rate) {
        if (rate > MAX_VAT_RATE) revert InvalidVATRate();
        _;
    }

    constructor() {
        authorizedProcessors[msg.sender] = true;
        vatRates.push(DEFAULT_VAT_RATE);
        refundCounter = 0;
        totalRefunded = 0;
    }

    /**
     * @dev Submit a VAT refund claim
     */
    function submitVATRefund(
        string memory vatRegNo,
        string memory receiptNo,
        uint256 billAmount,
        uint256 vatAmount,
        string memory currency,
        string memory documentHash
    ) external whenNotPaused validAmount(billAmount) validAmount(vatAmount) {
        require(
            vatAmount <= billAmount,
            "VAT amount cannot exceed bill amount"
        );
        require(!usedReceiptNumbers[receiptNo], "Receipt number already used");

        refundCounter++;
        uint256 refundId = refundCounter;

        // Calculate refund amount (1:1 with VAT amount for now)
        uint256 refundAmount = vatAmount;

        VATRefund storage refund = refunds[refundId];
        refund.id = refundId;
        refund.applicant = msg.sender;
        refund.vatRegNo = vatRegNo;
        refund.receiptNo = receiptNo;
        refund.billAmount = billAmount;
        refund.vatAmount = vatAmount;
        refund.refundAmount = refundAmount;
        refund.currency = currency;
        refund.documentHash = documentHash;
        refund.timestamp = block.timestamp;
        refund.status = RefundStatus.Pending;
        refund.processor = address(0);
        refund.transactionHash = "";

        applicantRefunds[msg.sender].push(refundId);
        usedReceiptNumbers[receiptNo] = true;

        emit VATRefundSubmitted(
            refundId,
            msg.sender,
            vatAmount,
            refundAmount,
            vatRegNo
        );
    }

    /**
     * @dev Process VAT refund with native token (MATIC)
     */
    function processVATRefund(
        uint256 refundId,
        bool approve
    ) external payable nonReentrant onlyAuthorizedProcessor whenNotPaused {
        VATRefund storage refund = refunds[refundId];

        if (refund.id == 0) revert RefundNotFound();
        require(
            refund.status == RefundStatus.Pending,
            "Refund already processed"
        );

        if (approve) {
            require(
                msg.value >= refund.refundAmount,
                "Insufficient payment amount"
            );

            // Transfer refund to applicant
            (bool success, ) = payable(refund.applicant).call{
                value: refund.refundAmount
            }("");
            require(success, "Refund transfer failed");

            refund.status = RefundStatus.Processed;
            totalRefunded += refund.refundAmount;

            // Return excess payment if any
            if (msg.value > refund.refundAmount) {
                (bool returnSuccess, ) = payable(msg.sender).call{
                    value: msg.value - refund.refundAmount
                }("");
                require(returnSuccess, "Excess return failed");
            }
        } else {
            refund.status = RefundStatus.Rejected;
        }

        refund.processor = msg.sender;

        emit VATRefundProcessed(
            refundId,
            refund.applicant,
            refund.refundAmount,
            msg.sender,
            refund.status
        );
    }

    /**
     * @dev Process VAT refund with ERC20 token
     */
    function processVATRefundToken(
        address tokenAddress,
        uint256 refundId,
        bool approve
    ) external nonReentrant onlyAuthorizedProcessor whenNotPaused {
        VATRefund storage refund = refunds[refundId];

        if (refund.id == 0) revert RefundNotFound();
        require(
            refund.status == RefundStatus.Pending,
            "Refund already processed"
        );

        if (approve) {
            IERC20 token = IERC20(tokenAddress);
            require(
                token.balanceOf(msg.sender) >= refund.refundAmount,
                "Insufficient token balance"
            );
            require(
                token.allowance(msg.sender, address(this)) >=
                    refund.refundAmount,
                "Insufficient allowance"
            );

            // Transfer tokens to applicant
            require(
                token.transferFrom(
                    msg.sender,
                    refund.applicant,
                    refund.refundAmount
                ),
                "Token transfer failed"
            );

            refund.status = RefundStatus.Processed;
            totalRefunded += refund.refundAmount;
        } else {
            refund.status = RefundStatus.Rejected;
        }

        refund.processor = msg.sender;

        emit VATRefundProcessed(
            refundId,
            refund.applicant,
            refund.refundAmount,
            msg.sender,
            refund.status
        );
    }

    /**
     * @dev Get refund history for an applicant
     */
    function getRefundHistory(
        address applicant
    ) external view returns (uint256[] memory) {
        return applicantRefunds[applicant];
    }

    /**
     * @dev Get all pending refunds
     */
    function getPendingRefunds() external view returns (uint256[] memory) {
        uint256[] memory tempArray = new uint256[](refundCounter);
        uint256 pendingCount = 0;

        for (uint256 i = 1; i <= refundCounter; i++) {
            if (refunds[i].status == RefundStatus.Pending) {
                tempArray[pendingCount] = i;
                pendingCount++;
            }
        }

        // Create array with exact size
        uint256[] memory pendingRefunds = new uint256[](pendingCount);
        for (uint256 i = 0; i < pendingCount; i++) {
            pendingRefunds[i] = tempArray[i];
        }

        return pendingRefunds;
    }

    /**
     * @dev Get refund details by ID
     */
    function getRefund(
        uint256 refundId
    ) external view returns (VATRefund memory) {
        return refunds[refundId];
    }

    /**
     * @dev Calculate VAT amount from bill amount
     */
    function calculateVATAmount(
        uint256 billAmount,
        uint256 vatRate
    ) external pure validVATRate(vatRate) returns (uint256) {
        return (billAmount * vatRate) / (100 + vatRate);
    }

    /**
     * @dev Get statistics
     */
    function getRefundStats()
        external
        view
        returns (uint256 totalRefunds, uint256 totalAmount)
    {
        return (refundCounter, totalRefunded);
    }

    /**
     * @dev Add authorized processor
     */
    function addAuthorizedProcessor(address processor) external onlyOwner {
        authorizedProcessors[processor] = true;
        emit ProcessorAdded(processor);
    }

    /**
     * @dev Remove authorized processor
     */
    function removeAuthorizedProcessor(address processor) external onlyOwner {
        authorizedProcessors[processor] = false;
        emit ProcessorRemoved(processor);
    }

    /**
     * @dev Add new VAT rate
     */
    function addVATRate(uint256 rate) external onlyOwner validVATRate(rate) {
        vatRates.push(rate);
        emit VATRateUpdated(rate);
    }

    /**
     * @dev Get all VAT rates
     */
    function getVATRates() external view returns (uint256[] memory) {
        return vatRates;
    }

    /**
     * @dev Update receipt number usage (admin function for corrections)
     */
    function updateReceiptUsage(
        string memory receiptNo,
        bool used
    ) external onlyOwner {
        usedReceiptNumbers[receiptNo] = used;
    }

    /**
     * @dev Check if receipt number is used
     */
    function isReceiptUsed(
        string memory receiptNo
    ) external view returns (bool) {
        return usedReceiptNumbers[receiptNo];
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
