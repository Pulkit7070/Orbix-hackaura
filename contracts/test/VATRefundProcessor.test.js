const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("VATRefundProcessor", function () {
  let VATRefundProcessor;
  let vatRefundProcessor;
  let owner;
  let addr1;
  let addr2;

  beforeEach(async function () {
    VATRefundProcessor = await ethers.getContractFactory("VATRefundProcessor");
    [owner, addr1, addr2] = await ethers.getSigners();
    vatRefundProcessor = await VATRefundProcessor.deploy();
    await vatRefundProcessor.deployed();
  });

  describe("Deployment", function () {
    it("Should set the right owner", async function () {
      expect(await vatRefundProcessor.owner()).to.equal(owner.address);
    });

    it("Should authorize the deployer", async function () {
      expect(await vatRefundProcessor.authorizedProcessors(owner.address)).to.equal(true);
    });

    it("Should set default VAT rate", async function () {
      const vatRates = await vatRefundProcessor.getVATRates();
      expect(vatRates[0]).to.equal(20);
    });
  });

  describe("VAT Refund Submission", function () {
    it("Should submit VAT refund claim", async function () {
      await expect(
        vatRefundProcessor.connect(addr1).submitVATRefund(
          "VAT123456",
          "REC001",
          ethers.utils.parseEther("100"),
          ethers.utils.parseEther("20"),
          "MATIC",
          "QmHash123"
        )
      ).to.emit(vatRefundProcessor, "VATRefundSubmitted");

      const refundHistory = await vatRefundProcessor.getRefundHistory(addr1.address);
      expect(refundHistory.length).to.equal(1);
      
      const refund = await vatRefundProcessor.getRefund(1);
      expect(refund.applicant).to.equal(addr1.address);
      expect(refund.billAmount).to.equal(ethers.utils.parseEther("100"));
    });

    it("Should reject duplicate receipt numbers", async function () {
      await vatRefundProcessor.connect(addr1).submitVATRefund(
        "VAT123456",
        "REC001",
        ethers.utils.parseEther("100"),
        ethers.utils.parseEther("20"),
        "MATIC",
        "QmHash123"
      );

      await expect(
        vatRefundProcessor.connect(addr2).submitVATRefund(
          "VAT789012",
          "REC001", // Same receipt number
          ethers.utils.parseEther("50"),
          ethers.utils.parseEther("10"),
          "MATIC",
          "QmHash456"
        )
      ).to.be.revertedWith("Receipt number already used");
    });

    it("Should reject VAT amount greater than bill amount", async function () {
      await expect(
        vatRefundProcessor.connect(addr1).submitVATRefund(
          "VAT123456",
          "REC001",
          ethers.utils.parseEther("100"),
          ethers.utils.parseEther("150"), // VAT > Bill
          "MATIC",
          "QmHash123"
        )
      ).to.be.revertedWith("VAT amount cannot exceed bill amount");
    });
  });

  describe("VAT Refund Processing", function () {
    beforeEach(async function () {
      // Submit a refund claim first
      await vatRefundProcessor.connect(addr1).submitVATRefund(
        "VAT123456",
        "REC001",
        ethers.utils.parseEther("100"),
        ethers.utils.parseEther("20"),
        "MATIC",
        "QmHash123"
      );
    });

    it("Should process VAT refund with approval", async function () {
      const refundAmount = ethers.utils.parseEther("20");
      
      await expect(
        vatRefundProcessor.processVATRefund(1, true, { value: refundAmount })
      ).to.emit(vatRefundProcessor, "VATRefundProcessed");

      const refund = await vatRefundProcessor.getRefund(1);
      expect(refund.status).to.equal(3); // RefundStatus.Processed
      expect(refund.processor).to.equal(owner.address);
    });

    it("Should process VAT refund with rejection", async function () {
      await expect(
        vatRefundProcessor.processVATRefund(1, false)
      ).to.emit(vatRefundProcessor, "VATRefundProcessed");

      const refund = await vatRefundProcessor.getRefund(1);
      expect(refund.status).to.equal(2); // RefundStatus.Rejected
    });

    it("Should reject insufficient payment amount", async function () {
      const insufficientAmount = ethers.utils.parseEther("10"); // Less than refund amount
      
      await expect(
        vatRefundProcessor.processVATRefund(1, true, { value: insufficientAmount })
      ).to.be.revertedWith("Insufficient payment amount");
    });
  });

  describe("Utility Functions", function () {
    it("Should calculate VAT amount correctly", async function () {
      const billAmount = ethers.utils.parseEther("120");
      const vatRate = 20;
      
      const calculatedVAT = await vatRefundProcessor.calculateVATAmount(billAmount, vatRate);
      const expectedVAT = ethers.utils.parseEther("20"); // 120 * 20 / (100 + 20) = 20
      
      expect(calculatedVAT).to.equal(expectedVAT);
    });

    it("Should get pending refunds", async function () {
      await vatRefundProcessor.connect(addr1).submitVATRefund(
        "VAT123456",
        "REC001",
        ethers.utils.parseEther("100"),
        ethers.utils.parseEther("20"),
        "MATIC",
        "QmHash123"
      );

      const pendingRefunds = await vatRefundProcessor.getPendingRefunds();
      expect(pendingRefunds.length).to.equal(1);
      expect(pendingRefunds[0]).to.equal(1);
    });

    it("Should get refund statistics", async function () {
      await vatRefundProcessor.connect(addr1).submitVATRefund(
        "VAT123456",
        "REC001",
        ethers.utils.parseEther("100"),
        ethers.utils.parseEther("20"),
        "MATIC",
        "QmHash123"
      );

      const [totalRefunds, totalAmount] = await vatRefundProcessor.getRefundStats();
      expect(totalRefunds).to.equal(1);
      expect(totalAmount).to.equal(0); // No refunds processed yet
    });
  });

  describe("Authorization and Management", function () {
    it("Should add authorized processor", async function () {
      await vatRefundProcessor.addAuthorizedProcessor(addr1.address);
      expect(await vatRefundProcessor.authorizedProcessors(addr1.address)).to.equal(true);
    });

    it("Should add new VAT rate", async function () {
      await vatRefundProcessor.addVATRate(25);
      const vatRates = await vatRefundProcessor.getVATRates();
      expect(vatRates[1]).to.equal(25);
    });

    it("Should reject VAT rate above maximum", async function () {
      await expect(
        vatRefundProcessor.addVATRate(60) // Above MAX_VAT_RATE (50)
      ).to.be.revertedWithCustomError(vatRefundProcessor, "InvalidVATRate");
    });
  });
});