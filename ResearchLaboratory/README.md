# ResearchLaboratory 

A decentralized scientific research management platform on Stacks blockchain for coordinating studies, managing scientist teams, and tracking experimental progress with peer-review governance.

## Overview

ResearchLaboratory enables lab directors to fund scientific studies while researchers collaborate on experiments and earn stipends. Blockchain ensures transparent grant allocation, fair stipend distribution, and democratic peer reviews.

## Key Features

- **Multi-Study Management**: Coordinate multiple research projects
- **Peer Review Governance**: Democratic validation for publications
- **Experiment Tracking**: Design and compensate individual experiments
- **H-Index System**: Reputation-based scientist ranking
- **Grant Management**: Transparent funding allocation
- **Milestone Stipends**: Automatic payment upon experiment completion

## Study Stages

- **Proposal** (0): Initial research planning
- **Data Collection** (1): Active experimentation
- **Analysis** (2): Peer review period
- **Published** (3): Successfully completed
- **Rejected** (4): Cancelled by director

## Smart Contract Functions

### Director Functions
- `onboard-scientist`: Register researchers
- `submit-study`: Approve new research studies
- `suspend-lab/resume-lab`: Emergency controls

### Principal Investigator Functions
- `advance-study-stage`: Move study through phases
- `design-experiment`: Add experiments to study

### Scientist Functions
- `conclude-experiment`: Complete assigned experiments
- `peer-review-study`: Vote on analysis quality
- `withdraw-stipend`: Collect earned funds

### Financial
- `allocate-grants`: Deposit research funding
- `emergency-defund`: Director emergency withdrawal

## H-Index System

Scientists earn points through:
- **Concluding Experiments**: +10 points
- **Peer Reviewing**: +10 points

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Director-only action |
| u101 | Resource not found |
| u102 | Unauthorized access |
| u103 | Invalid input |
| u104 | Insufficient funding |
| u105 | Already exists |
| u106 | Invalid stage transition |
| u107 | Study not active |
| u108 | Experiment completed |
| u109 | Insufficient peer reviews |
| u110 | Lab suspended |

## Use Cases

1. **Academic Research**: Fund university studies
2. **Clinical Trials**: Track medical experiments
3. **Field Studies**: Manage environmental research
4. **Lab Experiments**: Coordinate chemistry/physics work
5. **Data Science**: Oversee computational research

