# Decentralized Database Smart Contract

A robust, production-ready Clarity smart contract that implements a decentralized database with comprehensive CRUD operations, role-based access control, and advanced data management features.

## Features

### Core Database Operations
- **Create Records**: Store data with metadata, categories, and visibility settings
- **Read Records**: Retrieve records with access control validation
- **Update Records**: Modify existing records with proper authorization
- **Delete Records**: Remove records with permission checks

### Access Control System
- **Role-Based Permissions**: Grant read, write, delete, and admin privileges
- **Record-Level Access**: Fine-grained permissions for specific records
- **Public/Private Records**: Control record visibility
- **Owner-Based Security**: Record owners have full control over their data

### Advanced Features
- **Batch Operations**: Create multiple records in a single transaction
- **Category Management**: Organize records with automatic statistics tracking
- **Contract Pause/Unpause**: Emergency control mechanism for contract owner
- **Record Ownership Transfer**: Change record ownership securely
- **Comprehensive Metadata**: Support for additional data fields

## Contract Structure

### Data Storage
- **Records Map**: Stores all database records with timestamps and metadata
- **User Permissions Map**: Manages global user permissions
- **Record Access Map**: Controls specific record access rights
- **Category Stats Map**: Tracks record counts by category

### Error Codes
- `u1001`: Unauthorized operation
- `u1002`: Record not found
- `u1003`: Record already exists
- `u1004`: Invalid data provided
- `u1005`: Access denied (contract paused)
- `u1006`: Invalid permission level
- `u1007`: Invalid input format

## Usage Examples

### Creating a Record
```clarity
(contract-call? .database-contract create-record 
  "Sample data content" 
  true 
  "general" 
  "Created by user"
)
```

### Updating a Record
```clarity
(contract-call? .database-contract update-record 
  u1 
  "Updated data content" 
  "Modified metadata"
)
```

### Granting Permissions
```clarity
(contract-call? .database-contract grant-permissions 
  'SP1ABC...DEF 
  true 
  true 
  false 
  false
)
```

### Batch Creating Records
```clarity
(contract-call? .database-contract batch-create-records 
  [
    { data: "Record 1", is-public: true, category: "test", metadata: "meta1" }
    { data: "Record 2", is-public: false, category: "private", metadata: "meta2" }
  ]
)
```

## Security Features

### Input Validation
- All user inputs are validated and sanitized
- String length limits enforced
- Record ID range validation
- Data integrity checks

### Access Control
- Multi-layer permission system
- Owner-based security model
- Admin privilege escalation
- Emergency pause functionality

### Data Protection
- Immutable timestamps
- Ownership tracking
- Category-based organization
- Metadata preservation

## Deployment Notes

### Prerequisites
- Stacks blockchain environment
- Clarity compiler v2.0+
- Sufficient STX for deployment

### Contract Initialization
The contract automatically initializes with:
- Contract deployer as owner with full admin rights
- Next record ID starting at 1
- Total records counter at 0
- Contract in active (non-paused) state

### Gas Optimization
- Efficient data structures
- Minimal storage operations
- Optimized validation functions
- Batch operation support

## Administrative Functions

### Contract Management
- `pause-contract`: Emergency stop functionality
- `unpause-contract`: Resume contract operations
- `emergency-delete-record`: Owner-only record removal

### Permission Management
- `grant-permissions`: Assign global user permissions
- `grant-record-access`: Grant specific record access
- `revoke-record-access`: Remove record access rights

## Best Practices

### For Users
- Always validate data before submission
- Use appropriate categories for organization
- Set proper visibility for sensitive data
- Include meaningful metadata

### For Administrators
- Regularly monitor contract usage
- Implement proper backup strategies
- Use emergency functions sparingly
- Maintain clear permission hierarchies

## Technical Specifications

- **Maximum Data Length**: 256 characters
- **Maximum Category Length**: 64 characters
- **Maximum Metadata Length**: 128 characters
- **Batch Operation Limit**: 5 records per transaction
- **Total Contract Size**: Under 300 lines of code
