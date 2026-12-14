import { ethers } from "ethers";
import fs from "fs";

async function main() {
  // 1. Connect directly to the Hardhat node
  const provider = new ethers.JsonRpcProvider("http://127.0.0.1:8545");
  
  // 2. Use Account #0 (the deployer)
  const signer = await provider.getSigner(0);

  // 3. Read the compiled artifact (ABI + Bytecode)
  const artifactPath = "./artifacts/contracts/ProofOfRepair.sol/ProofOfRepair.json";
  const artifact = JSON.parse(fs.readFileSync(artifactPath, "utf8"));

  // 4. Deploy the contract manually
  const factory = new ethers.ContractFactory(artifact.abi, artifact.bytecode, signer);
  console.log("Deploying contract...");
  const contract = await factory.deploy();
  
  await contract.waitForDeployment();
  
  console.log("Contract successfully deployed to:", await contract.getAddress());
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});