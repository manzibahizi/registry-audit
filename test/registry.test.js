const { expect } = require("chai");
const { ethers } = require("hardhat");
const h = ethers.id("file");

async function setup(name) {
  const [admin, stranger, issuer] = await ethers.getSigners();
  const reg = await ethers.deployContract(name);
  return { admin, stranger, issuer, reg };
}

describe("Registry (before)", () => {
  it("lets a stranger anchor, with duplicates and empty data", async () => {
    const { reg, stranger } = await setup("Registry");
    await reg.connect(stranger).anchor("", ethers.ZeroHash);
    await reg.anchor("cid", h);
    await reg.anchor("cid", h);
    expect((await reg.records(2)).fileHash).to.equal(h);
  });
});

describe("RegistryFixed (after)", () => {
  it("F1: only approved issuers can anchor", async () => {
    const { reg, stranger, issuer } = await setup("RegistryFixed");
    await expect(reg.connect(stranger).anchor("cid", h)).to.be.revertedWithCustomError(reg, "NotAuthorised");
    await expect(reg.connect(stranger).setIssuer(stranger.address, true)).to.be.revertedWithCustomError(reg, "NotAuthorised");
    await reg.setIssuer(issuer.address, true);
    await expect(reg.connect(issuer).anchor("cid", h)).to.emit(reg, "Anchored").withArgs(0, "cid", h, issuer.address);
  });
  it("F2: a record can be revoked once, by an authorised account", async () => {
    const { reg, stranger } = await setup("RegistryFixed");
    await reg.anchor("cid", h);
    await expect(reg.connect(stranger).revoke(0)).to.be.revertedWithCustomError(reg, "NotAuthorised");
    await reg.revoke(0);
    expect((await reg.records(0)).revoked).to.equal(true);
    await expect(reg.revoke(0)).to.be.revertedWithCustomError(reg, "AlreadyRevoked");
  });
  it("F3: rejects a duplicate hash", async () => {
    const { reg } = await setup("RegistryFixed");
    await reg.anchor("cid", h);
    await expect(reg.anchor("cid2", h)).to.be.revertedWithCustomError(reg, "AlreadyAnchored");
  });
  it("F4: rejects a zero hash, empty CID and long CID", async () => {
    const { reg } = await setup("RegistryFixed");
    await expect(reg.anchor("cid", ethers.ZeroHash)).to.be.revertedWithCustomError(reg, "ZeroHash");
    await expect(reg.anchor("", h)).to.be.revertedWithCustomError(reg, "BadCid");
    await expect(reg.anchor("a".repeat(101), h)).to.be.revertedWithCustomError(reg, "BadCid");
  });
});
