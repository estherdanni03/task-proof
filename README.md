
## Overview

TaskProof is a decentralized smart contract system built on the Stacks blockchain that enables gig workers to track their productivity, build verifiable reputation, and establish trust through blockchain-based proof of work completion.

## 🎯 Core Features

### Task Management
- **Task Creation**: Clients can create tasks with detailed specifications, deadlines, and payment terms
- **Task Assignment**: Workers can claim available tasks based on their skills and availability
- **Progress Tracking**: Real-time updates on task completion status
- **Milestone System**: Break down complex tasks into manageable milestones

### Reputation System
- **Performance Scoring**: Automated calculation of worker performance metrics
- **Completion Rate**: Track percentage of successfully completed tasks
- **Quality Rating**: Client feedback system for work quality assessment
- **Reliability Score**: Measure consistency and timeliness of deliveries

### Proof-of-Productivity
- **Immutable Records**: All task completions recorded permanently on blockchain
- **Verification System**: Cryptographic proof of work completion
- **Portfolio Building**: Workers can showcase their verified accomplishments
- **Trust Metrics**: Transparent reputation scoring for both workers and clients

## 🏗️ Smart Contract Architecture

### Core Components

1. **Task Registry**: Central repository for all tasks
2. **User Profiles**: Worker and client profile management
3. **Reputation Engine**: Automated scoring and rating system
4. **Payment Escrow**: Secure payment holding and release mechanism
5. **Dispute Resolution**: Basic arbitration system for conflicts

### Data Structures

- **Tasks**: ID, title, description, client, worker, status, payment, deadline
- **Users**: Principal, reputation score, completion rate, total tasks
- **Reviews**: Task ID, reviewer, rating, feedback, timestamp
- **Milestones**: Task ID, description, status, completion date

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- [Stacks Wallet](https://www.hiro.so/wallet) for testing
- Node.js (for running tests)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd task-proof
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## 📋 Usage Examples

### For Gig Workers

1. **Register as Worker**:
   - Create profile with skills and experience
   - Set availability and preferred task types

2. **Find and Claim Tasks**:
   - Browse available tasks by category
   - Claim tasks matching your skills
   - Commit to completion timeline

3. **Complete Work**:
   - Update progress through milestones
   - Submit completed work for review
   - Receive payment upon approval

### For Clients

1. **Create Tasks**:
   - Define project requirements clearly
   - Set fair compensation and deadlines
   - Specify quality expectations

2. **Review Applications**:
   - Evaluate worker profiles and reputation
   - Assign tasks to qualified candidates
   - Monitor progress throughout completion

3. **Provide Feedback**:
   - Review completed work quality
   - Rate worker performance
   - Release payment through escrow

## 🔒 Security Features

- **Principal-based Access Control**: Only authorized users can perform specific actions
- **Escrow Protection**: Payments held securely until work completion
- **Immutable Audit Trail**: All transactions recorded permanently
- **Dispute Prevention**: Clear terms and automated enforcement

## 🧪 Testing

The contract includes comprehensive tests covering:
- Task creation and management workflows
- Reputation calculation accuracy
- Payment escrow functionality
- Edge cases and error conditions

Run tests with:
```bash
clarinet test
```

## 📊 Contract Functions

### Public Functions
- `create-task`: Create new work task
- `claim-task`: Worker claims available task
- `complete-task`: Mark task as completed
- `review-task`: Client reviews completed work
- `update-milestone`: Update task progress

### Read-Only Functions
- `get-task`: Retrieve task details
- `get-user-reputation`: Get user's reputation score
- `get-task-history`: View user's task history
- `calculate-completion-rate`: Calculate success rate

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🙏 Acknowledgments

- Built on Stacks blockchain platform
- Developed using Clarinet development environment
- Inspired by the growing gig economy and need for trust verification

## 📞 Support

For questions and support:
- Open an issue on GitHub
- Contact the development team
- Join our community Discord

---

**TaskProof** - Building trust in the gig economy, one task at a time. 🚀