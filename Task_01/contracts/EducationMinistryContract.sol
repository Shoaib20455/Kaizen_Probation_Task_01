// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./UniversityContract.sol";

contract EducationMinistryContract {
    address public ministryAddress;

    struct Document {
        uint256 studentId;
        string ipfsHash;
    }

    struct ValidationRequest {
        uint256 requestId;
        address universityAddress;
        bool isValidated;
        string studentDetails; // Added student details
    }

    struct University {
        string name;
        address universityAddress;
        bool exists;
    }

    address[] public approvedUniversityAddresses;
    mapping(uint256 => Document) public documents;
    mapping(address => University) public approvedUniversities; // Updated to store University structs
    mapping(uint256 => ValidationRequest) public validationRequests;
    mapping(uint256 => uint256) private requestIdToIndex;
    uint256[] public approvedValidationRequestIds;

    event UniversityAdded(address indexed universityAddress, string name);
    event UniversityUpdated(address indexed oldAddress, address indexed newAddress, string newName);
    event UniversityDeleted(address indexed universityAddress);
    event DocumentStored(uint256 studentId, string ipfsHash);
    event ValidationRequestReceived(uint256 requestId, address indexed university, string studentDetails);
    event DocumentValidated(uint256 requestId);
    event ValidationRequestSubmitted(uint requestId, address indexed university, string studentDetails);
    event RequestValidated(uint requestId, address indexed university);
    event ValidationCompleted(uint256 requestId, address universityAddress, ValidationRequest requestData);
    uint256[] public pendingValidationRequestIds;

    constructor() {
        ministryAddress = msg.sender;
    }

    function storeDocument(uint256 studentId, string memory ipfsHash) public {
        documents[studentId] = Document(studentId, ipfsHash);
        emit DocumentStored(studentId, ipfsHash);
    }

    function getDocument(uint256 studentId) public view returns (string memory) {
        return documents[studentId].ipfsHash;
    }

   function validateDocumentAndNotifyUniversity(uint256 requestId, address universityAddress) public {
    require(requestId > 0, "Request ID is invalid");
    require(universityAddress != address(0), "University address is required");
    require(validationRequests[requestId].requestId != 0, "Validation request does not exist");

    bool isApprovedUniversity = checkIfApprovedUniversity(universityAddress);
    require(isApprovedUniversity, "University is not approved for validation");

    validationRequests[requestId].isValidated = true;
    approvedValidationRequestIds.push(requestId); // Add to approved list
    emit ValidationCompleted(requestId, universityAddress, validationRequests[requestId]);

    removeValidationRequest(requestId); // Remove from pending list
}

    function checkIfApprovedUniversity(address universityAddress) internal view returns (bool) {
        return approvedUniversities[universityAddress].exists; // Check if the university exists
    }

    function submitValidationRequest(uint256 requestId, string memory studentDetails, address universityAddress) public {
    require(universityAddress != address(0), "University address is required");
    require(validationRequests[requestId].requestId == 0, "Validation request already exists");
    require(bytes(studentDetails).length > 0, "Student details cannot be empty");

    validationRequests[requestId] = ValidationRequest({
        requestId: requestId,
        universityAddress: universityAddress,
        studentDetails: studentDetails,
        isValidated: false
    });
    pendingValidationRequestIds.push(requestId);

    emit ValidationRequestReceived(requestId, universityAddress, studentDetails);


}

    function getPendingValidationRequests() public view returns (ValidationRequest[] memory) {
        uint256 count = pendingValidationRequestIds.length;
        ValidationRequest[] memory requests = new ValidationRequest[](count);

        for (uint256 i = 0; i < count; i++) {
            uint256 requestId = pendingValidationRequestIds[i];
            requests[i] = validationRequests[requestId];
        }
        return requests;
    }

    function removeValidationRequest(uint256 requestId) internal {
        uint256 index = requestIdToIndex[requestId];
        uint256 lastIndex = pendingValidationRequestIds.length - 1;

        if (index != lastIndex) {
            uint256 lastRequestId = pendingValidationRequestIds[lastIndex];
            pendingValidationRequestIds[index] = lastRequestId;
            requestIdToIndex[lastRequestId] = index;
        }

        pendingValidationRequestIds.pop();
        delete requestIdToIndex[requestId];
    }

    function doesValidationRequestExist(uint256 requestId) public view returns (bool) {
        return validationRequests[requestId].requestId != 0;
    }

   function getApprovedValidationRequests(address universityAddress) public view returns (ValidationRequest[] memory) {
    uint256 count = 0;

    // First, count the number of approved requests for the specified university
    for (uint256 i = 0; i < approvedValidationRequestIds.length; i++) {
        uint256 requestId = approvedValidationRequestIds[i];
        if (validationRequests[requestId].universityAddress == universityAddress) {
            count++;
        }
    }

    // Create an array to hold the approved requests
    ValidationRequest[] memory approvedRequests = new ValidationRequest[](count);
    uint256 index = 0;

    // Populate the array with the approved requests
    for (uint256 i = 0; i < approvedValidationRequestIds.length; i++) {
        uint256 requestId = approvedValidationRequestIds[i];
        if (validationRequests[requestId].universityAddress == universityAddress) {
            approvedRequests[index] = validationRequests[requestId];
            index++;
        }
    }

    return approvedRequests;
}
    struct EmployerRequest {
        uint id;
        string name;
        string company;
        string email;
        string cnic;
        string designation;
        string purpose;
        bool approved;
        bool exists;
        address employerAddress;
    }

    mapping(uint => EmployerRequest) public employerRequests;
    mapping(address => bool) public approvedEmployers;
    uint public employerRequestCount;

    event EmployerRequestSubmitted(uint indexed id, string name, string company);
    event EmployerRequestValidated(uint indexed id, bool approved);

    modifier onlyMinistry() {
        require(msg.sender == ministryAddress, "Only Ministry can validate requests");
        _;
    }

    function requestEmployerAccess(
        string memory _name,
        string memory _company,
        string memory _email,
        string memory _cnic,
        string memory _designation,
        string memory _purpose
    ) public returns (uint) {
        for (uint i = 1; i <= employerRequestCount; i++) {
            if (employerRequests[i].employerAddress == msg.sender && employerRequests[i].exists) {
                revert("You have already submitted a request.");
            }
        }

        employerRequestCount++;

        EmployerRequest storage newRequest = employerRequests[employerRequestCount];
        newRequest.id = employerRequestCount;
        newRequest.name = _name;
        newRequest.company = _company;
        newRequest.email = _email;
        newRequest.cnic = _cnic;
        newRequest.designation = _designation;
        newRequest.purpose = _purpose;
        newRequest.approved = false;
        newRequest.exists = true;
        newRequest.employerAddress = msg.sender;

        emit EmployerRequestSubmitted(employerRequestCount, _name, _company);
        return employerRequestCount;
    }

    function getPendingEmployerRequests() public view onlyMinistry returns (EmployerRequest[] memory) {
        uint pendingCount = 0;

        for (uint i = 1; i <= employerRequestCount; i++) {
            if (!employerRequests[i].approved && employerRequests[i].exists) {
                pendingCount++;
            }
        }

        EmployerRequest[] memory pendingRequests = new EmployerRequest[](pendingCount);
        uint index = 0;

        for (uint i = 1; i <= employerRequestCount; i++) {
            if (!employerRequests[i].approved && employerRequests[i].exists) {
                pendingRequests[index] = employerRequests[i];
                index++;
            }
        }

        return pendingRequests;
    }

    function validateEmployerAccess(uint _id, bool _approve) public onlyMinistry {
        EmployerRequest storage request = employerRequests[_id];

        require(request.exists, "Invalid request ID");
        require(!request.approved, "Request is already approved");

        request.approved = _approve;

        if (_approve) {
            approvedEmployers[request.employerAddress] = true;
        }

        emit EmployerRequestValidated(_id, _approve);
    }

    function isEmployerApproved(address _employer) external view returns (bool) {
        return approvedEmployers[_employer] == true;
    }

    function addUniversity(string memory _name, address _universityAddress) public onlyMinistry {
        require(!approvedUniversities[_universityAddress].exists, "University already exists");

        approvedUniversities[_universityAddress] = University({
            name: _name,
            universityAddress: _universityAddress,
            exists: true
        });
        approvedUniversityAddresses.push(_universityAddress);

        emit UniversityAdded(_universityAddress, _name);
    }

    function getApprovedUniversities() public view returns (University[] memory) {
        University[] memory universities = new University[](approvedUniversityAddresses.length);

        for (uint i = 0; i < approvedUniversityAddresses.length; i++) {
            universities[i] = approvedUniversities[approvedUniversityAddresses[i]];
        }

        return universities;
    }

    function updateUniversity(address oldAddress, address newAddress, string memory newName) public onlyMinistry {
        require(approvedUniversities[oldAddress].exists, "University does not exist");
        require(!approvedUniversities[newAddress].exists || newAddress == oldAddress, "New address already exists");

        // Remove the old university entry
        delete approvedUniversities[oldAddress];

        // Add the new university entry
        approvedUniversities[newAddress] = University({
            name: newName,
            universityAddress: newAddress,
            exists: true
        });

        // Update the approvedUniversityAddresses array
        for (uint i = 0; i < approvedUniversityAddresses.length; i++) {
            if (approvedUniversityAddresses[i] == oldAddress) {
                approvedUniversityAddresses[i] = newAddress;
                break;
            }
        }

        emit UniversityUpdated(oldAddress, newAddress, newName);
    }

    function deleteUniversity(address universityAddress) public onlyMinistry {
        require(approvedUniversities[universityAddress].exists, "University does not exist");

        // Remove the university from the mapping
        delete approvedUniversities[universityAddress];

        // Remove the university address from the array
        for (uint i = 0; i < approvedUniversityAddresses.length; i++) {
            if (approvedUniversityAddresses[i] == universityAddress) {
                // Swap with the last element and pop
                approvedUniversityAddresses[i] = approvedUniversityAddresses[approvedUniversityAddresses.length - 1];
                approvedUniversityAddresses.pop();
                break;
            }
        }

        emit UniversityDeleted(universityAddress);
    }
}