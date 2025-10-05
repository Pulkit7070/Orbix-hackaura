const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("PaymentProcessor", function () {
  let PaymentProcessor;
  let paymentProcessor;
  let owner;
  let addr1;
  let addr2;

  beforeEach(async function () {
    PaymentProcessor = await ethers.getContractFactory("PaymentProcessor");
    [owner, addr1, addr2] = await ethers.getSigners();
    paymentProcessor = await PaymentProcessor.deploy();
    await paymentProcessor.deployed();
  });

  describe("Deployment", function () {
    it("Should set the right owner", async function () {
      expect(await paymentProcessor.owner()).to.equal(owner.address);
    });

    it("Should authorize the deployer", async function () {
      expect(await paymentProcessor.authorizedAccounts(owner.address)).to.equal(true);
    });
  });

  describe("Payment Processing", function () {
    it("Should process MATIC payment", async function () {
      const amount = ethers.utils.parseEther("1.0");
      
      await expect(
        paymentProcessor.processPayment(
          addr1.address,
          "MATIC",
          0, // PaymentType.Payroll
          "EMP001",
          { value: amount }
        )
      ).to.emit(paymentProcessor, "PaymentProcessed");

      const paymentHistory = await paymentProcessor.getPaymentHistory(owner.address);
      expect(paymentHistory.length).to.equal(1);
      
      const payment = await paymentProcessor.getPayment(1);
      expect(payment.amount).to.equal(amount);
      expect(payment.to).to.equal(addr1.address);
    });

    it("Should process bulk payments", async function () {
      const recipients = [addr1.address, addr2.address];
      const amounts = [ethers.utils.parseEther("1.0"), ethers.utils.parseEther("2.0")];
      const totalAmount = ethers.utils.parseEther("3.0");

      await expect(
        paymentProcessor.processBulkPayment(recipients, amounts, "MATIC", { value: totalAmount })
      ).to.emit(paymentProcessor, "BulkPaymentProcessed");

      const bulkHistory = await paymentProcessor.getBulkPaymentHistory(owner.address);
      expect(bulkHistory.length).to.equal(1);
    });

    it("Should reject payment with zero amount", async function () {
      await expect(
        paymentProcessor.processPayment(addr1.address, "MATIC", 0, "EMP001", { value: 0 })
      ).to.be.revertedWithCustomError(paymentProcessor, "InvalidAmount");
    });
  });

  describe("Authorization", function () {
    it("Should add authorized account", async function () {
      await paymentProcessor.addAuthorizedAccount(addr1.address);
      expect(await paymentProcessor.authorizedAccounts(addr1.address)).to.equal(true);
    });

    it("Should remove authorized account", async function () {
      await paymentProcessor.addAuthorizedAccount(addr1.address);
      await paymentProcessor.removeAuthorizedAccount(addr1.address);
      expect(await paymentProcessor.authorizedAccounts(addr1.address)).to.equal(false);
    });
  });

  describe("Emergency Functions", function () {
    it("Should allow owner to pause contract", async function () {
      await paymentProcessor.pause();
      expect(await paymentProcessor.paused()).to.equal(true);
    });

    it("Should allow emergency withdrawal", async function () {
      // Send some MATIC to contract
      await owner.sendTransaction({
        to: paymentProcessor.address,
        value: ethers.utils.parseEther("1.0")
      });

      const initialBalance = await owner.getBalance();
      await paymentProcessor.emergencyWithdraw();
      const finalBalance = await owner.getBalance();
      
      expect(finalBalance).to.be.gt(initialBalance);
    });
  });
});