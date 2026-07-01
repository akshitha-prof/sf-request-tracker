# Request Tracker — Trigger & Flow Automation

This adds server-side and declarative automation on top of the existing
Apex + LWC Request Tracker app.

## What's included

| File | Purpose |
|---|---|
| `triggers/RequestTrigger.trigger` | Single trigger on `Request__c`, delegates to a handler class (trigger handler pattern) |
| `classes/RequestTriggerHandler.cls` | Bulk-safe logic: default status on insert, blocks illegal Closed→Open transitions, auto-assigns new requests to a queue by type, stamps `Closed_Date__c` on closure |
| `classes/RequestTriggerHandlerTest.cls` | Test class covering single-record and 200-record bulk inserts — required for deployment (75%+ org-wide coverage) |
| `flows/Request_Priority_Routing.flow-meta.xml` | Record-Triggered Flow: when a request is marked **High** priority, checks the current owner's open-request load and reassigns to an escalation queue if they're over threshold, then emails the owner |
| `objects/Request__c/fields/*.field-meta.xml` | Supporting fields: `Status__c`, `Priority__c`, `Request_Type__c`, `Closed_Date__c` |

## Why a Trigger *and* a Flow

- **Trigger** handles logic too complex/conditional for declarative tools — validating status transitions, bulk queue assignment, timestamp stamping.
- **Flow** handles the simpler, more visual business rule (priority-based escalation) — easier for a non-developer teammate to read and maintain later.

This mirrors real Salesforce dev practice: default to Flow, reach for Apex only when Flow can't cleanly express the logic.

## Deploying

```bash
sfdx force:source:deploy -p force-app --targetusername <your-org-alias>
# or, with the newer CLI:
sf project deploy start --source-dir force-app --target-org <your-org-alias>
```

## Running tests

```bash
sf apex run test --class-names RequestTriggerHandlerTest --result-format human --code-coverage
```
