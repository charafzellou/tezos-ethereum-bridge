import { loadFixture } from "@nomicfoundation/hardhat-toolbox/network-helpers";
import { expect } from "chai";
import { ethers } from "hardhat";

async function deployFixture() {
  const [admin, alice, bob] = await ethers.getSigners();
  const token = await (await ethers.getContractFactory("GLDToken")).deploy(1000n);
  const vault = await (await ethers.getContractFactory("LPVault")).deploy(admin.address, token);
  for (const user of [alice, bob]) {
    await token.transfer(user.address, 300n);
    await token.connect(user).approve(vault, 300n);
  }
  return { admin, alice, bob, token, vault };
}

describe("Admin-only functions", function () {
  it("rejects bridgeTransfer from another account", async function () {
    const { alice, bob, vault } = await loadFixture(deployFixture);
    await expect(vault.connect(alice).bridgeTransfer(bob.address, 10n)).to.be.revertedWith(
      "Only admin",
    );
  });

  it("lets the admin call bridgeTransfer", async function () {
    const { bob, token, vault } = await loadFixture(deployFixture);
    await token.approve(vault, 10n);
    await vault.bridgeTransfer(bob.address, 10n);
    expect(await vault.lpShares(bob)).to.equal(10n);
  });

  it("rejects mint from another account", async function () {
    const { alice, token } = await loadFixture(deployFixture);
    await expect(token.connect(alice).mint(1n)).to.be.revertedWith("Only admin");
  });

  it("lets the token deployer mint", async function () {
    const { admin, token } = await loadFixture(deployFixture);
    await expect(token.mint(5n)).to.changeTokenBalance(token, admin, 5n);
  });
});
