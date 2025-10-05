const hre = require("hardhat");

async function main() {
  console.log("Starting deployment to", hre.network.name);

  // Get the ContractFactory and Signers here.
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying contracts with the account:", deployer.address);
  console.log("Account balance:", (await deployer.getBalance()).toString());

  // Deploy PaymentProcessor
  console.log("\n🚀 Deploying PaymentProcessor...");
  const PaymentProcessor = await hre.ethers.getContractFactory("PaymentProcessor");
  const paymentProcessor = await PaymentProcessor.deploy();
  await paymentProcessor.deployed();
  console.log("✅ PaymentProcessor deployed to:", paymentProcessor.address);

  // Deploy VATRefundProcessor
  console.log("\n🚀 Deploying VATRefundProcessor...");
  const VATRefundProcessor = await hre.ethers.getContractFactory("VATRefundProcessor");
  const vatRefundProcessor = await VATRefundProcessor.deploy();
  await vatRefundProcessor.deployed();
  console.log("✅ VATRefundProcessor deployed to:", vatRefundProcessor.address);

  // Log deployment summary
  console.log("\n📋 Deployment Summary:");
  console.log("=======================");
  console.log("Network:", hre.network.name);
  console.log("PaymentProcessor:", paymentProcessor.address);
  console.log("VATRefundProcessor:", vatRefundProcessor.address);
  console.log("Deployer:", deployer.address);

  // Verify contracts on Polygonscan (if not local network)
  if (hre.network.name !== "hardhat" && hre.network.name !== "localhost") {
    console.log("\n🔍 Verifying contracts...");
    
    try {
      await hre.run("verify:verify", {
        address: paymentProcessor.address,
        constructorArguments: [],
      });
      console.log("✅ PaymentProcessor verified");
    } catch (error) {
      console.log("❌ PaymentProcessor verification failed:", error.message);
    }

    try {
      await hre.run("verify:verify", {
        address: vatRefundProcessor.address,
        constructorArguments: [],
      });
      console.log("✅ VATRefundProcessor verified");
    } catch (error) {
      console.log("❌ VATRefundProcessor verification failed:", error.message);
    }
  }

  // Save deployment addresses to a file
  const fs = require('fs');
  const deploymentInfo = {
    network: hre.network.name,
    chainId: hre.network.config.chainId,
    contracts: {
      PaymentProcessor: paymentProcessor.address,
      VATRefundProcessor: vatRefundProcessor.address
    },
    deployer: deployer.address,
    deploymentTime: new Date().toISOString()
  };

  fs.writeFileSync(
    `deployments-${hre.network.name}.json`,
    JSON.stringify(deploymentInfo, null, 2)
  );
  console.log(`\n💾 Deployment info saved to deployments-${hre.network.name}.json`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });