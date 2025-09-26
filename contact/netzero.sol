// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

/**
 * @title NetZero
 * @dev Smart contract for carbon credit tokenization and offset tracking
 * @author NetZero Team
 */
contract NetZero is ERC721, Ownable, ReentrancyGuard {
    
    // Struct to represent a carbon credit
    struct CarbonCredit {
        uint256 tokenId;
        uint256 co2Amount; // Amount of CO2 offset in tons
        string projectName;
        string location;
        uint256 issuedDate;
        bool isRetired; // True if credit has been used for offsetting
        address issuer;
    }
    
    // State variables
    mapping(uint256 => CarbonCredit) public carbonCredits;
    mapping(address => uint256) public totalOffsetsBy;
    mapping(string => bool) public verifiedProjects;
    
    uint256 private _tokenIdCounter;
    uint256 public totalCO2Offset;
    
    // Events
    event CarbonCreditIssued(
        uint256 indexed tokenId,
        address indexed issuer,
        uint256 co2Amount,
        string projectName
    );
    
    event CarbonCreditRetired(
        uint256 indexed tokenId,
        address indexed retiredBy,
        uint256 co2Amount
    );
    
    event ProjectVerified(string projectName, address verifier);
    
    // Modifiers
    modifier onlyVerifiedProject(string memory projectName) {
        require(verifiedProjects[projectName], "Project not verified");
        _;
    }
    
    constructor() ERC721("NetZero Carbon Credits", "NZCC") Ownable(msg.sender) {}
    
    /**
     * @dev Core Function 1: Issue carbon credits for verified environmental projects
     * @param recipient Address to receive the carbon credit NFT
     * @param co2Amount Amount of CO2 offset in tons
     * @param projectName Name of the environmental project
     * @param location Geographic location of the project
     */
    function issueCarbonCredit(
        address recipient,
        uint256 co2Amount,
        string memory projectName,
        string memory location
    ) external onlyOwner onlyVerifiedProject(projectName) {
        require(co2Amount > 0, "CO2 amount must be greater than 0");
        require(bytes(projectName).length > 0, "Project name cannot be empty");
        require(recipient != address(0), "Invalid recipient address");
        
        uint256 newTokenId = _tokenIdCounter++;
        
        // Create carbon credit
        carbonCredits[newTokenId] = CarbonCredit({
            tokenId: newTokenId,
            co2Amount: co2Amount,
            projectName: projectName,
            location: location,
            issuedDate: block.timestamp,
            isRetired: false,
            issuer: msg.sender
        });
        
        // Mint NFT to recipient
        _safeMint(recipient, newTokenId);
        
        emit CarbonCreditIssued(newTokenId, msg.sender, co2Amount, projectName);
    }
    
    /**
     * @dev Core Function 2: Retire carbon credits to offset carbon footprint
     * @param tokenId ID of the carbon credit to retire
     */
    function retireCarbonCredit(uint256 tokenId) external nonReentrant {
        require(_ownerOf(tokenId) != address(0), "Token does not exist");
        require(ownerOf(tokenId) == msg.sender || getApproved(tokenId) == msg.sender || isApprovedForAll(ownerOf(tokenId), msg.sender), "Not authorized for this token");
        require(!carbonCredits[tokenId].isRetired, "Credit already retired");
        
        // Mark credit as retired
        carbonCredits[tokenId].isRetired = true;
        
        // Update global and user offset tracking
        uint256 co2Amount = carbonCredits[tokenId].co2Amount;
        totalCO2Offset += co2Amount;
        totalOffsetsBy[msg.sender] += co2Amount;
        
        // Burn the NFT since it's now retired
        _burn(tokenId);
        
        emit CarbonCreditRetired(tokenId, msg.sender, co2Amount);
    }
    
    /**
     * @dev Core Function 3: Verify environmental projects for carbon credit eligibility
     * @param projectName Name of the project to verify
     */
    function verifyProject(string memory projectName) external onlyOwner {
        require(bytes(projectName).length > 0, "Project name cannot be empty");
        require(!verifiedProjects[projectName], "Project already verified");
        
        verifiedProjects[projectName] = true;
        
        emit ProjectVerified(projectName, msg.sender);
    }
    
    // View functions
    function getCarbonCredit(uint256 tokenId) external view returns (CarbonCredit memory) {
        require(_ownerOf(tokenId) != address(0), "Token does not exist");
        return carbonCredits[tokenId];
    }
    
    function getUserOffsets(address user) external view returns (uint256) {
        return totalOffsetsBy[user];
    }
    
    function isProjectVerified(string memory projectName) external view returns (bool) {
        return verifiedProjects[projectName];
    }
    
    function getTotalTokensIssued() external view returns (uint256) {
        return _tokenIdCounter;
    }
    
    // Override required by Solidity for multiple inheritance
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
