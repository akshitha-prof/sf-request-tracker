/**
 * RequestTriggerHandler
 * ----------------------
 * All business logic for RequestTrigger lives here (trigger handler pattern).
 * Every method is written to be bulk-safe — it operates on the full Trigger.new
 * list rather than assuming a single record, since Salesforce can pass up to
 * 200 records into a trigger in one transaction.
 */
public with sharing class RequestTriggerHandler {

    private static final String STATUS_OPEN = 'Open';
    private static final String STATUS_ESCALATED = 'Escalated';
    private static final String STATUS_CLOSED = 'Closed';

    /**
     * Before Insert: give every new request a default status so downstream
     * automation (list views, the Flow, reports) always has a value to key off.
     */
    public static void setDefaultStatus(List<Request__c> newRequests) {
        for (Request__c req : newRequests) {
            if (String.isBlank(req.Status__c)) {
                req.Status__c = STATUS_OPEN;
            }
        }
    }

    /**
     * Before Update: block illegal status transitions (e.g. Closed -> Open
     * without going through re-open logic). Keeps data integrity server-side
     * regardless of which UI (LWC, Flow, API) made the change.
     */
    public static void validateStatusTransition(List<Request__c> newRequests, Map<Id, Request__c> oldMap) {
        for (Request__c req : newRequests) {
            Request__c oldReq = oldMap.get(req.Id);
            if (oldReq.Status__c == STATUS_CLOSED && req.Status__c == STATUS_OPEN) {
                req.addError('A closed request cannot be reopened directly. Create a follow-up request instead.');
            }
        }
    }

    /**
     * After Insert: auto-assign new requests to a queue/owner based on request
     * type, so nothing sits unassigned. Uses a single bulk query for all
     * request types in the batch instead of querying per record.
     */
    public static void autoAssignOwner(List<Request__c> newRequests) {
        Set<String> requestTypes = new Set<String>();
        for (Request__c req : newRequests) {
            if (String.isNotBlank(req.Request_Type__c)) {
                requestTypes.add(req.Request_Type__c);
            }
        }
        if (requestTypes.isEmpty()) {
            return;
        }

        Map<String, Id> typeToQueueId = new Map<String, Id>();
        for (Group g : [
            SELECT Id, DeveloperName
            FROM Group
            WHERE Type = 'Queue' AND DeveloperName IN :requestTypes
        ]) {
            typeToQueueId.put(g.DeveloperName, g.Id);
        }

        List<Request__c> toUpdate = new List<Request__c>();
        for (Request__c req : newRequests) {
            Id queueId = typeToQueueId.get(req.Request_Type__c);
            if (queueId != null && req.OwnerId != queueId) {
                toUpdate.add(new Request__c(Id = req.Id, OwnerId = queueId));
            }
        }
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }

    /**
     * After Update: when a request moves to Closed, log the closure time so
     * SLA reporting has a clean timestamp instead of relying on LastModifiedDate.
     */
    public static void notifyOnClosure(List<Request__c> newRequests, Map<Id, Request__c> oldMap) {
        List<Request__c> toUpdate = new List<Request__c>();
        for (Request__c req : newRequests) {
            Request__c oldReq = oldMap.get(req.Id);
            if (req.Status__c == STATUS_CLOSED && oldReq.Status__c != STATUS_CLOSED) {
                toUpdate.add(new Request__c(Id = req.Id, Closed_Date__c = System.now()));
            }
        }
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }
}
