import { expect } from "chai";
import { network } from "hardhat";

const { ethers } = await network.connect();

describe("UniversityContract", function () {
  let universityContract: any;
  let educationMinistry: any;
  let owner: any;
  let university: any;
  let student: any;

  beforeEach(async function () {
    [owner, university, student] = await ethers.getSigners();

    const EducationMinistryContractFactory = await ethers.getContractFactory("EducationMinistryContract");
    educationMinistry = await EducationMinistryContractFactory.deploy();
    await educationMinistry.waitForDeployment();

    const UniversityContractFactory = await ethers.getContractFactory("UniversityContract");
    universityContract = await UniversityContractFactory.deploy(await educationMinistry.getAddress());
    await universityContract.waitForDeployment();

    // Add university to approved list
    await (educationMinistry as any).addUniversity("Test University", university.address);
  });

  describe("Deployment", function () {
    it("Should set the right education ministry contract", async function () {
      expect(await (universityContract as any).educationMinistryContract()).to.equal(await educationMinistry.getAddress());
    });

    it("Should set the university address", async function () {
      expect(await (universityContract as any).universityAddress()).to.equal(owner.address);
    });
  });

  describe("Verification Requests", function () {
    it("Should add verification request", async function () {
      const requestId = 1;
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (universityContract as any).addVerificationRequest(requestId, studentDetails, student.address, university.address);
      
      const request = await (universityContract as any).verificationRequests(requestId);
      expect(request.requestId).to.equal(requestId);
      expect(request.student).to.equal(student.address);
    });

    it("Should get pending requests for university", async function () {
      const requestId = 1;
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (universityContract as any).addVerificationRequest(requestId, studentDetails, student.address, university.address);
      
      const pendingRequests = await (universityContract as any).getPendingRequests(university.address);
      expect(pendingRequests).to.have.lengthOf(1);
      expect(pendingRequests[0].requestId).to.equal(requestId);
    });

    it("Should verify request and send validation", async function () {
      const requestId = 1;
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (universityContract as any).addVerificationRequest(requestId, studentDetails, student.address, university.address);
      await (universityContract as any).connect(university).verifyRequestAndSendValidation(requestId);
      
      const request = await (universityContract as any).verificationRequests(requestId);
      expect(request.status).to.equal(1); // Verified status
    });

    it("Should reject request", async function () {
      const requestId = 1;
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (universityContract as any).addVerificationRequest(requestId, studentDetails, student.address, university.address);
      await (universityContract as any).connect(university).rejectRequest(requestId);
      
      const request = await (universityContract as any).verificationRequests(requestId);
      expect(request.status).to.equal(2); // Rejected status
    });
  });

  describe("Student Management", function () {
    it("Should store student details", async function () {
      const studentId = "12345";
      const name = "John Doe";
      const degree = "Computer Science";
      
      await (universityContract as any).storeStudentDetails(studentId, name, degree);
      
      const studentDetails = await (universityContract as any).getStudentDetails(studentId);
      expect(studentDetails[0]).to.equal(studentId);
      expect(studentDetails[1]).to.equal(name);
      expect(studentDetails[2]).to.equal(degree);
    });

    it("Should store student document", async function () {
      const requestId = 1;
      const studentId = "12345";
      const name = "John Doe";
      const degree = "Computer Science";
      const encryptedIpfsHash = "QmEncryptedHash";
      const actualIpfsHash = "QmActualHash";
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (universityContract as any).addVerificationRequest(requestId, studentDetails, student.address, university.address);
      await (universityContract as any).storeStudentDocument(
        requestId,
        studentId,
        name,
        degree,
        encryptedIpfsHash,
        actualIpfsHash
      );
      
      const storedStudent = await (universityContract as any).getStudentDetails(studentId);
      expect(storedStudent[3]).to.equal(encryptedIpfsHash);
      expect(storedStudent[4]).to.equal(actualIpfsHash);
    });

    it("Should verify student document", async function () {
      const requestId = 1;
      const studentId = "12345";
      const name = "John Doe";
      const degree = "Computer Science";
      const encryptedIpfsHash = "QmEncryptedHash";
      const actualIpfsHash = "QmActualHash";
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (universityContract as any).addVerificationRequest(requestId, studentDetails, student.address, university.address);
      await (universityContract as any).storeStudentDocument(
        requestId,
        studentId,
        name,
        degree,
        encryptedIpfsHash,
        actualIpfsHash
      );
      
      const ipfsHash = await (universityContract as any).verifyStudentDocument(studentId);
      expect(ipfsHash).to.equal(actualIpfsHash);
    });

    it("Should get encrypted IPFS hash", async function () {
      const requestId = 1;
      const studentId = "12345";
      const name = "John Doe";
      const degree = "Computer Science";
      const encryptedIpfsHash = "QmEncryptedHash";
      const actualIpfsHash = "QmActualHash";
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (universityContract as any).addVerificationRequest(requestId, studentDetails, student.address, university.address);
      await (universityContract as any).storeStudentDocument(
        requestId,
        studentId,
        name,
        degree,
        encryptedIpfsHash,
        actualIpfsHash
      );
      
      const hash = await (universityContract as any).getEncryptedIpfsHash(studentId);
      expect(hash).to.equal(encryptedIpfsHash);
    });
  });

  describe("Request Status", function () {
    it("Should get request status by student ID", async function () {
      const requestId = 1;
      const studentId = "12345";
      const studentDetails = '{"rollNo":"12345","firstName":"John","lastName":"Doe"}';
      
      await (universityContract as any).addVerificationRequest(requestId, studentDetails, student.address, university.address);
      await (universityContract as any).connect(university).verifyRequestAndSendValidation(requestId);
      
      const status = await (universityContract as any).getRequestStatusByStudentId(studentId);
      expect(status).to.equal(1); // Verified status
    });
  });
});