// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.0;

import "./UniversityContract.sol";

contract StudentContract {
    UniversityContract public universityContract;

    struct DegreeVerificationRequest {
        uint requestId;
        string studentDetails;
        address student;
        address universityAddress; // Add this field
    }

    struct StudentDocument {
        string studentId;
        string ipfsHash;
    }

    uint public nextRequestId = 1;
    mapping(uint => DegreeVerificationRequest) public verificationRequests;
    mapping(string => StudentDocument) public studentDocuments;

    event DegreeVerificationRequested(uint requestId, address indexed student);
    event DocumentReceived(string studentId, string ipfsHash);

    constructor(address _universityContractAddress) {
        universityContract = UniversityContract(_universityContractAddress);
    }

    function requestDegreeVerification(string memory studentDetails, address universityAddress) public {
        require(universityAddress != address(0), "Invalid university address");

        uint requestId = nextRequestId++;
        verificationRequests[requestId] = DegreeVerificationRequest(
            requestId,
            studentDetails,
            msg.sender,
            universityAddress // Store the university address
        );
        emit DegreeVerificationRequested(requestId, msg.sender);

        // Forward to UniversityContract
        universityContract.addVerificationRequest(requestId, studentDetails, msg.sender, universityAddress);
    }

    // Function to receive and store the document
    function receiveDocument(string memory studentId, string memory ipfsHash) external {
        require(bytes(studentId).length > 0, "Student ID cannot be empty");
        require(bytes(ipfsHash).length > 0, "IPFS hash cannot be empty");

        // Store the student's document
        studentDocuments[studentId] = StudentDocument(studentId, ipfsHash);

        emit DocumentReceived(studentId, ipfsHash);
    }
}