/**
 * RequestTrigger
 * ----------------
 * Trigger on Request__c that delegates all logic to RequestTriggerHandler,
 * keeping the trigger itself declarative and easy to extend (one trigger per object pattern).
 */
trigger RequestTrigger on Request__c (before insert, before update, after insert, after update) {

    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            RequestTriggerHandler.setDefaultStatus(Trigger.new);
        }
        if (Trigger.isUpdate) {
            RequestTriggerHandler.validateStatusTransition(Trigger.new, Trigger.oldMap);
        }
    }

    if (Trigger.isAfter) {
        if (Trigger.isInsert) {
            RequestTriggerHandler.autoAssignOwner(Trigger.new);
        }
        if (Trigger.isUpdate) {
            RequestTriggerHandler.notifyOnClosure(Trigger.new, Trigger.oldMap);
        }
    }
}
