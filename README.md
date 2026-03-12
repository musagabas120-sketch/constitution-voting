
## Core Features
- Member registry with voting weights and optional council flag
- Submit proposals to amend rules/config or update constitution hash
- Weighted voting (for/against) within a time window
- Quorum and approval checks
- Finalization and execution of accepted proposals
- Admin emergency pause and basic member admin
- No cross-contract calls or trait usage

## Key Parameters
- Quorum percent (u0–u100)
- Approval percent (u0–u100)
- Voting period (blocks)
- Constitution hash (buff) and version

## Workflows
1. A member submits a proposal with a title, details-hash, and an action payload.
2. Members vote for or against during the active window.
3. Anyone can finalize after the end block; if thresholds are met, it’s accepted.
4. If the proposal has an executable action (e.g., change config), anyone can execute it once accepted.

## Repository Structure
- contracts/: Clarity contracts
- settings/: Clarinet network settings
- tests/: Test scaffolding
- docs/: PR and commit metadata

## Build and Check
- Install Clarinet: https://docs.hiro.so/clarinet
- Run: `clarinet check`

## Safety and Limits
- No external calls; all state is internal
- Admin controls: pause, manage members/weights
- Parameters can be updated via proposal

## License
MIT