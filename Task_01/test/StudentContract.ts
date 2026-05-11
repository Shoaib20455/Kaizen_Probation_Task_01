import { expect } from "chai";
import { network } from "hardhat";

const { ethers } = await network.connect();

describe("StudentContract", function () {
  async function deployContractsFixture() {
    const [ministry, university, student, other] = await ethers.getSigners();

    // Deploy EducationMinistryContract first
    const EducationMinistryContract = await ethers.getContractFactory("EducationMinistryContract");
    const educationMinistry = await EducationMinistryContract.deploy();
    await educationMinistry.waitForDeployment();

    // Add university to approved list
    await (educationMinistry as any).addUniversity("Test University", university.address);

    // Deploy UniversityContract
    const UniversityContract = await ethers.getContractFactory("UniversityContract");
    const universityContract = await UniversityContract.deploy(await educationMinistry.getAddress());
    await universityContract.waitForDeployment();

    // Deploy StudentContract
    const StudentContract = await ethers.getContractFactory("StudentContract");
    const studentContract = await StudentContract.deploy(await universityContract.getAddress());
    await studentContract.waitForDeployment();

    return {
      educationMinistry,
      universityContract,
      studentContract,
      ministry,
      university,
      student,
      other,
    };
  }

  describe("Deployment", function () {
    it("Should set the correct university contract address", async function () {
      const { studentContract, universityContract } = await deployContractsFixture();
      
      expect(await (studentContract as any).universityContract()).to.equal(await universityContract.getAddress());
    });
  });

  describe("Degree Verification Request", function () {
    it("Should allow student to request degree verification", async function () {
      const { studentContract, student, university } = await deployContractsFixture();
      
      const studentDetails = JSON.stringify({
        rollNo: "12345",
        firstName: "John",
        lastName: "Doe",
        degree: "Computer Science"
      });

      await expect(
        (studentContract as any).connect(student).requestDegreeVerification(studentDetails, university.address)
      )
        .to.emit(studentContract, "DegreeVerificationRequested")
        .withArgs(1, student.address);
    });

    it("Should reject request with invalid university address", async function () {
      const { studentContract, student } = await deployContractsFixture();
      
      const studentDetails = JSON.stringify({
        rollNo: "12345",
        firstName: "John",
        lastName: "Doe"
      });

      await expect(
        (studentContract as any).connect(student).requestDegreeVerification(studentDetails, ethers.ZeroAddress)
      ).to.be.revertedWith("Invalid university address");
    });

    it("Should increment request ID for each new request", async function () {
      const { studentContract, student, university } = await deployContractsFixture();
      
      const studentDetails = JSON.stringify({
        rollNo: "12345",
        firstName: "John",
        lastName: "Doe"
      });

      await (studentContract as any).connect(student).requestDegreeVerification(studentDetails, university.address);
      expect(await (studentContract as any).nextRequestId()).to.equal(2);

      await (studentContract as any).connect(student).requestDegreeVerification(studentDetails, university.address);
      expect(await (studentContract as any).nextRequestId()).to.equal(3);
    });
  });

  describe("Document Management", function () {
    it("Should allow receiving and storing student documents", async function () {
      const { studentContract, student } = await deployContractsFixture();
      
      const studentId = "12345";
      const ipfsHash = "QmTestHash123";

      await expect(
        (studentContract as any).connect(student).receiveDocument(studentId, ipfsHash)
      )
        .to.emit(studentContract, "DocumentReceived")
        .withArgs(studentId, ipfsHash);

      const document = await (studentContract as any).studentDocuments(studentId);
      expect(document.studentId).to.equal(studentId);
      expect(document.ipfsHash).to.equal(ipfsHash);
    });

    it("Should reject document with empty student ID", async function () {
      const { studentContract, student } = await deployContractsFixture();
      
      await expect(
        (studentContract as any).connect(student).receiveDocument("", "QmTestHash123")
      ).to.be.revertedWith("Student ID cannot be empty");
    });

    it("Should reject document with empty IPFS hash", async function () {
      const { studentContract, student } = await deployContractsFixture();
      
      await expect(
        (studentContract as any).connect(student).receiveDocument("12345", "")
      ).to.be.revertedWith("IPFS hash cannot be empty");
    });
  });

  describe("Verification Requests", function () {
    it("Should store verification request correctly", async function () {
      const { studentContract, student, university } = await deployContractsFixture();
      
      const studentDetails = JSON.stringify({
        rollNo: "12345",
        firstName: "John",
        lastName: "Doe"
      });

      await (studentContract as any).connect(student).requestDegreeVerification(studentDetails, university.address);
      
      const request = await (studentContract as any).verificationRequests(1);
      expect(request.requestId).to.equal(1);
      expect(request.studentDetails).to.equal(studentDetails);
      expect(request.student).to.equal(student.address);
      expect(request.universityAddress).to.equal(university.address);
    });
  });
});