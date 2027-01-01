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

describe("LPVault rewards", function () {
  it("has no claimRewards function while no rewards are funded", async function () {
    const { vault } = await loadFixture(deployFixture);
    expect(vault.interface.hasFunction("claimRewards")).to.equal(false);
  });

  it("still returns the stake through unstake", async function () {
    const { alice, token, vault } = await loadFixture(deployFixture);
    await vault.connect(alice).provideLiquidity(100n);
    await vault.connect(alice).stake(100n, 0n);

    await expect(vault.connect(alice).unstake(100n)).to.changeTokenBalances(
      token,
      [alice, vault],
      [100n, -100n],
    );
    expect(await vault.totalStaked()).to.equal(0n);
  });
});
