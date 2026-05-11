// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./EducationMinistryContract.sol";

contract UniversityContract {
    address public universityAddress; // State variable
    EducationMinistryContract public educationMinistryContract;

    enum VerificationStatus { Pending, Verified, Rejected }

    struct VerificationRequest {
        uint requestId;
        string studentDetails;
        address student;
        address universityAddress; // Field in struct
        VerificationStatus status;
        string ipfsHash; // Actual IPFS hash for the employer
    }

    struct Student {
        string studentId;
        string name;
        string degree;
        string encryptedIpfsHash; // Encrypted IPFS hash for the student
        string actualIpfsHash;    // Actual IPFS hash for the employer
    }
    mapping(uint => VerificationRequest) public verificationRequests;
    mapping(string => Student) public studentRecords;
    mapping(uint => bool) public documentIssuedStatus;
    uint public nextRequestId = 1;
    
    // Store pending request IDs for efficient lookup
    uint[] public pendingRequestIds;

    event RequestAdded(uint requestId, address indexed student);
    event RequestVerified(uint requestId, string ipfsHash, address indexed university);
    event ValidationRequested(uint requestId, address indexed university, string studentDetails);
    event StudentDetailsStored(string studentId, string name, string degree);
    event DocumentIssued(uint requestId, address indexed student, string ipfsHash);
    event DocumentIssuedStatusUpdated(uint requestId, bool status);
    event RequestRejected(uint requestId, address indexed university);

    

    constructor(address _educationMinistryContract) {
        require(_educationMinistryContract != address(0), "Invalid ministry contract address");
        educationMinistryContract = EducationMinistryContract(_educationMinistryContract);
        universityAddress = msg.sender; // Set the deployer as the university address
    }

    function addVerificationRequest(uint requestId, string memory studentDetails, address student, address _universityAddress) public {
        require(student != address(0), "Invalid student address");
        require(bytes(studentDetails).length > 0, "Student details cannot be empty");

        verificationRequests[requestId] = VerificationRequest(
            requestId,
            studentDetails,
            student,
            _universityAddress, // Use the parameter, not the state variable
            VerificationStatus.Pending,
            ""
        );

        pendingRequestIds.push(requestId);
        if (requestId >= nextRequestId) {
            nextRequestId = requestId + 1;
        }

        emit RequestAdded(requestId, student);
    }

    event RequestStatusUpdated(uint requestId, VerificationStatus status);
    event RequestIdRemoved(uint requestId);

function verifyRequestAndSendValidation(uint requestId) public {
    require(requestId > 0 && requestId < nextRequestId, "Invalid request ID");

    VerificationRequest storage request = verificationRequests[requestId];
    require(request.student != address(0), "Request does not exist");
    require(request.status == VerificationStatus.Pending, "Request already verified");

    require(
        !educationMinistryContract.doesValidationRequestExist(requestId),
        "Validation request already exists"
    );

    // Update the request status to Verified
    request.status = VerificationStatus.Verified;
    emit RequestStatusUpdated(requestId, VerificationStatus.Verified);

    // Remove the request ID from the pendingRequestIds array
    for (uint i = 0; i < pendingRequestIds.length; i++) {
        if (pendingRequestIds[i] == requestId) {
            // Swap with the last element and pop
            pendingRequestIds[i] = pendingRequestIds[pendingRequestIds.length - 1];
            pendingRequestIds.pop();
            emit RequestIdRemoved(requestId);
            break;
        }
    }

    emit RequestVerified(requestId, request.ipfsHash, msg.sender);

    // Submit the validation request to the Education Ministry
    educationMinistryContract.submitValidationRequest(requestId, request.studentDetails, msg.sender);
    emit ValidationRequested(requestId, msg.sender, request.studentDetails);
}






function rejectRequest(uint requestId) public {
    require(requestId > 0 && requestId < nextRequestId, "Invalid request ID");

    VerificationRequest storage request = verificationRequests[requestId];
    require(request.student != address(0), "Request does not exist");
    require(request.status == VerificationStatus.Pending, "Request already processed");
    require(request.universityAddress == msg.sender, "Unauthorized: Request does not belong to this university");

    // Update the request status to Rejected
    request.status = VerificationStatus.Rejected;
    emit RequestStatusUpdated(requestId, VerificationStatus.Rejected);

    // Remove the request ID from the pendingRequestIds array
    for (uint i = 0; i < pendingRequestIds.length; i++) {
        if (pendingRequestIds[i] == requestId) {
            // Swap with the last element and pop
            pendingRequestIds[i] = pendingRequestIds[pendingRequestIds.length - 1];
            pendingRequestIds.pop();
            emit RequestIdRemoved(requestId);
            break;
        }
    }

    emit RequestRejected(requestId, msg.sender);
}





    function updateIPFSHash(uint requestId, string memory ipfsHash) public {
        require(bytes(ipfsHash).length > 0, "IPFS hash is required");
        require(requestId > 0 && requestId < nextRequestId, "Invalid request ID");

        VerificationRequest storage request = verificationRequests[requestId];
        require(request.student != address(0), "Request does not exist");

        request.ipfsHash = ipfsHash;

        emit RequestVerified(requestId, ipfsHash, msg.sender);
        emit DocumentIssued(requestId, request.student, ipfsHash);
    }

    function storeStudentDocument(uint requestId, string memory studentId, string memory name, string memory degree, string memory encryptedIpfsHash, string memory actualIpfsHash) public {
        require(bytes(studentId).length > 0, "Student ID cannot be empty");
        require(bytes(encryptedIpfsHash).length > 0, "Encrypted IPFS hash cannot be empty");
        require(bytes(actualIpfsHash).length > 0, "Actual IPFS hash cannot be empty");
        require(requestId > 0 && requestId < nextRequestId, "Invalid request ID");

        VerificationRequest storage request = verificationRequests[requestId];
        require(request.student != address(0), "Request does not exist");

        // Store both the encrypted and actual IPFS hashes
        studentRecords[studentId] = Student(studentId, name, degree, encryptedIpfsHash, actualIpfsHash);
        request.ipfsHash = actualIpfsHash; // Store the actual IPFS hash for the employer

        emit DocumentIssued(requestId, request.student, actualIpfsHash);
    }

    function getPendingRequests(address _universityAddress) external view returns (VerificationRequest[] memory) {
    uint count = 0;

    // First, count the number of pending requests for the specified university
    for (uint i = 0; i < pendingRequestIds.length; i++) {
        uint requestId = pendingRequestIds[i];
        if (verificationRequests[requestId].universityAddress == _universityAddress && 
            verificationRequests[requestId].status == VerificationStatus.Pending) {
            count++;
        }
    }

    // Create an array to hold the pending requests
    VerificationRequest[] memory pendingRequests = new VerificationRequest[](count);
    uint index = 0;

    // Populate the array with the pending requests for the specified university
    for (uint i = 0; i < pendingRequestIds.length; i++) {
        uint requestId = pendingRequestIds[i];
        if (verificationRequests[requestId].universityAddress == _universityAddress && 
            verificationRequests[requestId].status == VerificationStatus.Pending) {
            pendingRequests[index] = verificationRequests[requestId];
            index++;
        }
    }

    return pendingRequests;
}

    function isRequestAlreadySubmitted(uint requestId) public view returns (bool) {
        return verificationRequests[requestId].status == VerificationStatus.Verified;
    }

    function storeStudentDetails(
        string memory studentId,
        string memory name,
        string memory degree
    ) public {
        require(bytes(studentId).length > 0, "Student ID cannot be empty");
        require(bytes(name).length > 0, "Student name cannot be empty");
        require(bytes(degree).length > 0, "Degree cannot be empty");

        studentRecords[studentId] = Student(studentId, name, degree, "", "");

        emit StudentDetailsStored(studentId, name, degree);
    }

    // Function to get student details by studentId
    function getStudentDetails(string memory studentId) public view returns (string memory, string memory, string memory, string memory, string memory) {
        Student memory student = studentRecords[studentId];
        require(bytes(student.studentId).length > 0, "Student not found"); // Ensure the student exists

        return (student.studentId, student.name, student.degree, student.encryptedIpfsHash, student.actualIpfsHash);
    }

    function verifyStudentDocument(string memory studentId) public view returns (string memory) {
        require(bytes(studentId).length > 0, "STUDENT_ID_EMPTY");
        Student memory student = studentRecords[studentId];
        require(bytes(student.studentId).length > 0, "STUDENT_NOT_FOUND"); // Ensure the student exists

        // Return the actual IPFS hash for the employer
        return student.actualIpfsHash;
    }

    function getEncryptedIpfsHash(string memory studentId) public view returns (string memory) {
        require(bytes(studentId).length > 0, "STUDENT_ID_EMPTY");
        // Check if student exists
        Student memory student = studentRecords[studentId];
        require(bytes(student.studentId).length > 0, "STUDENT_NOT_FOUND"); // ✅ Explicit error
        
        return student.encryptedIpfsHash; // Return the encrypted IPFS hash for the student
    }

     // Function to update document issued status
    function updateDocumentIssuedStatus(uint requestId, bool status) public {
        documentIssuedStatus[requestId] = status;
        emit DocumentIssuedStatusUpdated(requestId, status);
}

   // Function to get the request status of a student by their roll number
     function getRequestStatusByStudentId(string memory studentId) public view returns (VerificationStatus) {
    require(bytes(studentId).length > 0, "Student ID cannot be empty");

    uint latestRequestId = 0;
    VerificationStatus latestStatus = VerificationStatus.Pending;

    // Iterate through all requests to find the most recent one matching the student ID
    for (uint i = 0; i < nextRequestId; i++) {
        VerificationRequest storage request = verificationRequests[i];

        // Skip if the request does not exist
        if (request.student == address(0)) {
            continue;
        }

        // Parse the studentDetails JSON string to extract the roll number
        string memory studentDetails = request.studentDetails;
        string memory rollNo = extractRollNoFromStudentDetails(studentDetails);

        if (keccak256(bytes(rollNo)) == keccak256(bytes(studentId))) {
            if (i > latestRequestId) {
                latestRequestId = i;
                latestStatus = request.status;
            }
        }
    }

    if (latestRequestId == 0) {
        revert("No request found for the given student ID");
    }

    return latestStatus;
}

    // Helper function to extract rollNo from studentDetails JSON string
    function extractRollNoFromStudentDetails(string memory studentDetails) internal pure returns (string memory) {
        // Example JSON: {"rollNo":"12345","firstName":"John","lastName":"Doe",...}
        bytes memory studentDetailsBytes = bytes(studentDetails);
        uint startIndex = findSubstring(studentDetailsBytes, "rollNo");
        if (startIndex == 0) {
            return "";
        }

        // Find the start of the rollNo value
        startIndex += 9; // Skip "rollNo":"
        uint endIndex = startIndex;
        while (endIndex < studentDetailsBytes.length && studentDetailsBytes[endIndex] != '"') {
            endIndex++;
        }

        // Extract the rollNo
        bytes memory rollNoBytes = new bytes(endIndex - startIndex);
        for (uint i = startIndex; i < endIndex; i++) {
            rollNoBytes[i - startIndex] = studentDetailsBytes[i];
        }

        return string(rollNoBytes);
    }

    // Helper function to find a substring in a bytes array
    function findSubstring(bytes memory data, string memory substring) internal pure returns (uint) {
        bytes memory substringBytes = bytes(substring);
        for (uint i = 0; i < data.length - substringBytes.length + 1; i++) {
            bool isMatch = true;
            for (uint j = 0; j < substringBytes.length; j++) {
                if (data[i + j] != substringBytes[j]) {
                    isMatch = false;
                    break;
                }
            }
            if (isMatch) {
                return i;
            }
        }
        return 0;
    }
}