import { expect } from "chai";
import { network } from "hardhat";

const { ethers } = await network.connect();

describe("EducationMinistryContract", function () {
  let educationMinistry: any;
  let owner: any;
  let university: any;
  let employer: any;

  beforeEach(async function () {
    [owner, university, employer] = await ethers.getSigners();

    const EducationMinistryContractFactory = await ethers.getContractFactory("EducationMinistryContract");
    educationMinistry = await EducationMinistryContractFactory.deploy();
    await educationMinistry.waitForDeployment();
  });

  describe("Deployment", function () {
    it("Should set the right ministry address", async function () {
      expect(await (educationMinistry as any).ministryAddress()).to.equal(owner.address);
    });
  });

  describe("University Management", function () {
    it("Should add a university", async function () {
      await (educationMinistry as any).addUniversity("Test University", university.address);
      
      const universities = await (educationMinistry as any).getApprovedUniversities();
      expect(universities).to.have.lengthOf(1);
      expect(universities[0].name).to.equal("Test University");
      expect(universities[0].universityAddress).to.equal(university.address);
    });

    it("Should not allow non-ministry to add university", async function () {
      await expect(
        (educationMinistry as any).connect(university).addUniversity("Test University", university.address)
      ).to.be.revertedWith("Only Ministry can validate requests");
    });

    it("Should update university", async function () {
      const newUniversity = ethers.Wallet.createRandom();
      
      await (educationMinistry as any).addUniversity("Old University", university.address);
      await (educationMinistry as any).updateUniversity(university.address, newUniversity.address, "New University");
      
      const universities = await (educationMinistry as any).getApprovedUniversities();
      expect(universities[0].name).to.equal("New University");
      expect(universities[0].universityAddress).to.equal(newUniversity.address);
    });

    it("Should delete university", async function () {
      await (educationMinistry as any).addUniversity("Test University", university.address);
      await (educationMinistry as any).deleteUniversity(university.address);
      
      const universities = await (educationMinistry as any).getApprovedUniversities();
      expect(universities).to.have.lengthOf(0);
    });
  });

  describe("Document Management", function () {
    it("Should store and retrieve document", async function () {
      const studentId = 12345;
      const ipfsHash = "QmTestHash123";
      
      await (educationMinistry as any).storeDocument(studentId, ipfsHash);
      
      const retrievedHash = await (educationMinistry as any).getDocument(studentId);
      expect(retrievedHash).to.equal(ipfsHash);
    });
  });

  describe("Validation Requests", function () {
    beforeEach(async function () {
      await (educationMinistry as any).addUniversity("Test University", university.address);
    });

    it("Should submit validation request", async function () {
      const requestId = 1;
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (educationMinistry as any).connect(university).submitValidationRequest(requestId, studentDetails, university.address);
      
      const pendingRequests = await (educationMinistry as any).getPendingValidationRequests();
      expect(pendingRequests).to.have.lengthOf(1);
      expect(pendingRequests[0].requestId).to.equal(requestId);
    });

    it("Should validate document and notify university", async function () {
      const requestId = 1;
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (educationMinistry as any).connect(university).submitValidationRequest(requestId, studentDetails, university.address);
      await (educationMinistry as any).validateDocumentAndNotifyUniversity(requestId, university.address);
      
      const approvedRequests = await (educationMinistry as any).getApprovedValidationRequests(university.address);
      expect(approvedRequests).to.have.lengthOf(1);
    });
  });

  describe("Employer Management", function () {
    it("Should submit employer access request", async function () {
      const tx = await (educationMinistry as any).connect(employer).requestEmployerAccess(
        "John Employer",
        "Test Corp",
        "john@testcorp.com",
        "12345-6789012-3",
        "HR Manager",
        "Employee verification"
      );
      
      await expect(tx)
        .to.emit(educationMinistry, "EmployerRequestSubmitted")
        .withArgs(1, "John Employer", "Test Corp");
    });

    it("Should validate employer access", async function () {
      await (educationMinistry as any).connect(employer).requestEmployerAccess(
        "John Employer",
        "Test Corp",
        "john@testcorp.com",
        "12345-6789012-3",
        "HR Manager",
        "Employee verification"
      );
      
      await (educationMinistry as any).validateEmployerAccess(1, true);
      
      const isApproved = await (educationMinistry as any).isEmployerApproved(employer.address);
      expect(isApproved).to.be.true;
    });

    it("Should get pending employer requests", async function () {
      await (educationMinistry as any).connect(employer).requestEmployerAccess(
        "John Employer",
        "Test Corp",
        "john@testcorp.com",
        "12345-6789012-3",
        "HR Manager",
        "Employee verification"
      );
      
      const pendingRequests = await (educationMinistry as any).getPendingEmployerRequests();
      expect(pendingRequests).to.have.lengthOf(1);
      expect(pendingRequests[0].name).to.equal("John Employer");
    });
  });
});