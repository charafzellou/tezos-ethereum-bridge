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

describe("LPVault staking", function () {
  it("does not let staked shares be removed as liquidity", async function () {
    const { alice, vault } = await loadFixture(deployFixture);
    await vault.connect(alice).provideLiquidity(100n);
    await vault.connect(alice).stake(100n, 0n);

    await expect(vault.connect(alice).removeLiquidity(1n)).to.be.revertedWith(
      "Insufficient shares to remove",
    );
  });

  it("never pays out more than the deposit", async function () {
    const { alice, token, vault } = await loadFixture(deployFixture);
    await vault.connect(alice).provideLiquidity(100n);
    await vault.connect(alice).stake(60n, 0n);
    expect(await vault.totalLiquidity()).to.equal(40n);
    expect(await vault.totalStaked()).to.equal(60n);

    await vault.connect(alice).removeLiquidity(40n);
    await vault.connect(alice).unstake(60n);

    expect(await token.balanceOf(alice)).to.equal(300n);
    expect(await token.balanceOf(vault)).to.equal(0n);
    await expect(vault.connect(alice).unstake(1n)).to.be.reverted;
    await expect(vault.connect(alice).removeLiquidity(1n)).to.be.reverted;
  });
});
