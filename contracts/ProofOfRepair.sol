// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract ProofOfRepair {

    // ---------- Roles ----------
    address public manufacturer;
    mapping(address => bool) public authorizedProviders;

    // ---------- Data ----------
    struct Device {
        string serialNumber;
        address currentOwner;
        uint256 warrantyStart;
        uint256 warrantyEnd;
        bool exists;
    }

    struct RepairRecord {
        address serviceProvider;
        string repairType;
        string partsUsed;
        uint256 timestamp;
        bool underWarranty;
    }

    uint256 public deviceCount;
    mapping(uint256 => Device) public devices;
    mapping(uint256 => RepairRecord[]) private repairHistory;
    mapping(string => uint256) public serialToDeviceId; // serial => deviceId

    // ---------- Events ----------
    event DeviceRegistered(uint256 indexed deviceId, string serialNumber, address owner);
    event ProviderAuthorized(address indexed provider);
    event ProviderRevoked(address indexed provider);
    event RepairLogged(uint256 indexed deviceId, address indexed provider, bool underWarranty);
    event OwnershipTransferred(uint256 indexed deviceId, address from, address to);

    // ---------- Modifiers ----------
    modifier onlyManufacturer() {
        require(msg.sender == manufacturer, "Only manufacturer");
        _;
    }

    modifier onlyAuthorizedProvider() {
        require(authorizedProviders[msg.sender], "Not an authorized provider");
        _;
    }

    modifier deviceExists(uint256 deviceId) {
        require(devices[deviceId].exists, "Device does not exist");
        _;
    }

    constructor() {
        manufacturer = msg.sender;
    }

    // ---------- Manufacturer functions ----------

    function authorizeProvider(address provider) external onlyManufacturer {
        require(provider != address(0), "Invalid address");
        authorizedProviders[provider] = true;
        emit ProviderAuthorized(provider);
    }

    function revokeProvider(address provider) external onlyManufacturer {
        authorizedProviders[provider] = false;
        emit ProviderRevoked(provider);
    }

    function registerDevice(
        string calldata serialNumber,
        address owner,
        uint256 warrantyDays
    ) external onlyManufacturer returns (uint256) {
        require(owner != address(0), "Invalid owner");
        require(serialToDeviceId[serialNumber] == 0, "Serial already registered");

        deviceCount += 1;
        uint256 deviceId = deviceCount;

        devices[deviceId] = Device({
            serialNumber: serialNumber,
            currentOwner: owner,
            warrantyStart: block.timestamp,
            warrantyEnd: block.timestamp + (warrantyDays * 1 days),
            exists: true
        });

        serialToDeviceId[serialNumber] = deviceId;
        emit DeviceRegistered(deviceId, serialNumber, owner);
        return deviceId;
    }

    // ---------- Service provider functions ----------

    function logRepair(
        uint256 deviceId,
        string calldata repairType,
        string calldata partsUsed
    ) external onlyAuthorizedProvider deviceExists(deviceId) {
        Device storage d = devices[deviceId];
        bool withinWarranty = block.timestamp <= d.warrantyEnd;

        repairHistory[deviceId].push(RepairRecord({
            serviceProvider: msg.sender,
            repairType: repairType,
            partsUsed: partsUsed,
            timestamp: block.timestamp,
            underWarranty: withinWarranty
        }));

        emit RepairLogged(deviceId, msg.sender, withinWarranty);
    }

    // ---------- Owner functions ----------

    function transferOwnership(uint256 deviceId, address newOwner)
        external
        deviceExists(deviceId)
    {
        require(msg.sender == devices[deviceId].currentOwner, "Not the owner");
        require(newOwner != address(0), "Invalid new owner");
        address oldOwner = devices[deviceId].currentOwner;
        devices[deviceId].currentOwner = newOwner;
        emit OwnershipTransferred(deviceId, oldOwner, newOwner);
    }

    // ---------- View functions ----------

    function getRepairCount(uint256 deviceId)
        external
        view
        deviceExists(deviceId)
        returns (uint256)
    {
        return repairHistory[deviceId].length;
    }

    function getRepairRecord(uint256 deviceId, uint256 index)
        external
        view
        deviceExists(deviceId)
        returns (
            address serviceProvider,
            string memory repairType,
            string memory partsUsed,
            uint256 timestamp,
            bool underWarranty
        )
    {
        require(index < repairHistory[deviceId].length, "Index out of range");
        RepairRecord storage r = repairHistory[deviceId][index];
        return (r.serviceProvider, r.repairType, r.partsUsed, r.timestamp, r.underWarranty);
    }

    function getDevice(uint256 deviceId)
        external
        view
        deviceExists(deviceId)
        returns (
            string memory serialNumber,
            address currentOwner,
            uint256 warrantyStart,
            uint256 warrantyEnd
        )
    {
        Device storage d = devices[deviceId];
        return (d.serialNumber, d.currentOwner, d.warrantyStart, d.warrantyEnd);
    }
}