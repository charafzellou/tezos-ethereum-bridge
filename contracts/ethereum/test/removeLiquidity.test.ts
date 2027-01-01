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

describe("LPVault.removeLiquidity", function () {
  it("pays each provider only for their own shares", async function () {
    const { alice, bob, token, vault } = await loadFixture(deployFixture);
    await vault.connect(alice).provideLiquidity(100n);
    await vault.connect(bob).provideLiquidity(300n);

    await vault.connect(alice).removeLiquidity(100n);
    expect(await token.balanceOf(alice)).to.equal(300n);
    expect(await vault.totalLiquidity()).to.equal(300n);

    await vault.connect(bob).removeLiquidity(300n);
    expect(await token.balanceOf(bob)).to.equal(300n);
    expect(await token.balanceOf(vault)).to.equal(0n);
  });

  it("pays a partial withdrawal one token per share", async function () {
    const { alice, bob, token, vault } = await loadFixture(deployFixture);
    await vault.connect(alice).provideLiquidity(100n);
    await vault.connect(bob).provideLiquidity(300n);

    await vault.connect(alice).removeLiquidity(40n);
    expect(await token.balanceOf(alice)).to.equal(240n);
    expect(await vault.lpShares(alice)).to.equal(60n);
  });
});
