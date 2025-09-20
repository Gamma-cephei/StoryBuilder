# StoryBuilder

A community-driven creative writing system for interactive fiction development on the Stacks blockchain.

## Description

StoryBuilder is a decentralized platform that enables collaborative storytelling and interactive fiction creation. Writers can create stories, add chapters, collaborate with other authors, and engage with the community through a voting system. The platform supports both individual and collaborative writing modes, with built-in reputation tracking and content moderation through community governance.

## Features

- **Story Creation**: Create individual or collaborative stories with customizable metadata
- **Chapter Management**: Add chapters to stories with content length validation
- **Collaborative Writing**: Multi-author support with permission-based collaboration
- **Community Voting**: Upvote/downvote system for stories and chapters
- **User Profiles**: Track writing statistics and reputation scores
- **Content Moderation**: Lock stories based on community approval
- **Access Control**: Role-based permissions for story creators and collaborators

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v2
- **Epoch**: 2.5
- **Maximum Title Length**: 100 characters
- **Maximum Description Length**: 500 characters
- **Maximum Chapter Content Length**: 2000 characters
- **Minimum Votes Required to Lock**: 10 upvotes

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.5.0 or later
- Node.js v16 or later
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StoryBuilder
```

2. Navigate to the contract directory:
```bash
cd StoryBuilder_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Start local development environment:
```bash
clarinet console
```

## Usage Examples

### Creating a Story

```clarity
;; Create an individual story
(contract-call? .StoryBuilder create-story "My Adventure" "An epic journey begins" false)

;; Create a collaborative story
(contract-call? .StoryBuilder create-story "Community Tale" "A story written by many" true)
```

### Adding Chapters

```clarity
;; Add a chapter to story ID 1
(contract-call? .StoryBuilder add-chapter u1 "Chapter 1: The Beginning" "Once upon a time in a digital realm...")
```

### Voting on Content

```clarity
;; Upvote a story
(contract-call? .StoryBuilder vote-story u1 true)

;; Downvote a chapter
(contract-call? .StoryBuilder vote-chapter u1 false)
```

### Managing Collaborators

```clarity
;; Add a collaborator to a story (only story creator)
(contract-call? .StoryBuilder add-collaborator u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Setting User Profile

```clarity
;; Set username for reputation tracking
(contract-call? .StoryBuilder set-user-profile "storyteller42")
```

## Contract Functions Documentation

### Public Functions

#### `create-story`
Creates a new story with specified parameters.

**Parameters:**
- `title` (string-ascii 100): Story title
- `description` (string-ascii 500): Story description
- `is-collaborative` (bool): Whether story allows multiple authors

**Returns:** `(response uint uint)` - Story ID on success

#### `add-chapter`
Adds a new chapter to an existing story.

**Parameters:**
- `story-id` (uint): Target story ID
- `title` (string-ascii 100): Chapter title
- `content` (string-ascii 2000): Chapter content

**Returns:** `(response uint uint)` - Chapter ID on success

#### `vote-story`
Casts a vote on a story.

**Parameters:**
- `story-id` (uint): Target story ID
- `vote-up` (bool): True for upvote, false for downvote

**Returns:** `(response bool uint)` - Success status

#### `vote-chapter`
Casts a vote on a chapter.

**Parameters:**
- `chapter-id` (uint): Target chapter ID
- `vote-up` (bool): True for upvote, false for downvote

**Returns:** `(response bool uint)` - Success status

#### `add-collaborator`
Adds a collaborator to a collaborative story (creator only).

**Parameters:**
- `story-id` (uint): Target story ID
- `collaborator` (principal): Address of new collaborator

**Returns:** `(response bool uint)` - Success status

#### `lock-story`
Locks a story to prevent further modifications (creator only, requires minimum votes).

**Parameters:**
- `story-id` (uint): Target story ID

**Returns:** `(response bool uint)` - Success status

#### `set-user-profile`
Sets or updates user profile information.

**Parameters:**
- `username` (string-ascii 50): User's display name

**Returns:** `(response bool uint)` - Success status

### Read-Only Functions

#### `get-story`
Retrieves story information by ID.

**Parameters:**
- `story-id` (uint): Story ID

**Returns:** `(optional {...})` - Story data or none

#### `get-chapter`
Retrieves chapter information by ID.

**Parameters:**
- `chapter-id` (uint): Chapter ID

**Returns:** `(optional {...})` - Chapter data or none

#### `get-user-profile`
Retrieves user profile information.

**Parameters:**
- `user` (principal): User address

**Returns:** `(optional {...})` - User profile or none

#### `is-collaborator`
Checks if a user is a collaborator on a story.

**Parameters:**
- `story-id` (uint): Story ID
- `user` (principal): User address

**Returns:** `bool` - Collaboration status

#### `get-story-vote`
Retrieves user's vote on a story.

**Parameters:**
- `story-id` (uint): Story ID
- `user` (principal): Voter address

**Returns:** `(optional {...})` - Vote information or none

#### `get-chapter-vote`
Retrieves user's vote on a chapter.

**Parameters:**
- `chapter-id` (uint): Chapter ID
- `user` (principal): Voter address

**Returns:** `(optional {...})` - Vote information or none

### Error Codes

- `ERR_NOT_FOUND` (100): Resource not found
- `ERR_UNAUTHORIZED` (101): Insufficient permissions
- `ERR_INVALID_INPUT` (102): Invalid input parameters
- `ERR_ALREADY_EXISTS` (103): Resource already exists
- `ERR_STORY_LOCKED` (104): Story is locked for editing
- `ERR_INSUFFICIENT_VOTES` (105): Not enough votes to perform action

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Test contract functions:
```clarity
::get_contracts
(contract-call? .StoryBuilder create-story "Test Story" "Testing deployment" false)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review and apply deployment:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Access Controls

- **Story Creation**: Open to all users
- **Chapter Addition**: Restricted to story creators and approved collaborators
- **Collaboration Management**: Only story creators can add/remove collaborators
- **Story Locking**: Only story creators can lock stories (requires community approval)
- **Voting**: One vote per user per story/chapter, vote changes allowed

### Data Validation

- Title length: 1-100 characters
- Description length: 0-500 characters
- Chapter content: 1-2000 characters
- Username length: 1-50 characters

### Reputation System

- Story creation: +5 reputation points
- Chapter addition: +2 reputation points
- Reputation affects user standing but not permissions

### Community Governance

- Stories require minimum 10 upvotes before locking
- Collaborative stories require chapter approval for non-creators
- Voting system prevents spam through one-vote-per-user limitation

### Best Practices

1. **Input Validation**: Always validate user inputs before contract calls
2. **Permission Checks**: Verify user permissions before sensitive operations
3. **Vote Integrity**: Implement frontend checks to prevent duplicate voting attempts
4. **Content Moderation**: Consider implementing additional content filtering mechanisms
5. **Gas Optimization**: Batch operations when possible to reduce transaction costs

### Known Limitations

- No built-in content censorship beyond community voting
- Limited chapter content length may require pagination for longer stories
- Reputation system is cumulative only (no reputation decay)
- No mechanism for removing collaborators once added

## License

This project is licensed under the ISC License.

## Contributing

Contributions are welcome! Please follow the standard Clarity development practices and ensure all tests pass before submitting pull requests.

## Support

For questions and support, please open an issue in the project repository.