import { expect } from "chai";
import { ethers, ignition } from "hardhat";

import erc20Module from "../ignition/modules/ERC20";

describe("Ignition modules", function () {
  it("deploys the token and then the vault", async function () {
    const [admin] = await ethers.getSigners();
    const { esgiToken } = await ignition.deploy(erc20Module);

    // The vault module reads these when it is built.
    process.env.ESGI_TOKEN_ADDRESS = await esgiToken.getAddress();
    process.env.ETH_PUBLIC_KEY = admin.address;
    const { default: vaultModule } = await import("../ignition/modules/LPVault");
    const { lpVault } = await ignition.deploy(vaultModule);

    const vault = await ethers.getContractAt("LPVault", await lpVault.getAddress());
    expect(await vault.admin()).to.equal(admin.address);
    expect(await vault.token()).to.equal(await esgiToken.getAddress());
  });
});
