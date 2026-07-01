@isTest
private class RequestTriggerHandlerTest {

    @TestSetup
    static void setup() {
        Group q = new Group(Name = 'Bug', DeveloperName = 'Bug', Type = 'Queue');
        insert q;

        QueuesObject mapping = new QueuesObject(QueueId = q.Id, SobjectType = 'Request__c');
        insert mapping;
    }

    @isTest
    static void testDefaultStatusSetOnInsert() {
        Request__c req = new Request__c(Name = 'Test Request', Request_Type__c = 'Bug');

        Test.startTest();
        insert req;
        Test.stopTest();

        Request__c inserted = [SELECT Status__c FROM Request__c WHERE Id = :req.Id];
        System.assertEquals('Open', inserted.Status__c, 'New requests should default to Open status');
    }

    @isTest
    static void testAutoAssignToQueueOnInsert() {
        Request__c req = new Request__c(Name = 'Bug Request', Request_Type__c = 'Bug');

        Test.startTest();
        insert req;
        Test.stopTest();

        Request__c inserted = [SELECT OwnerId FROM Request__c WHERE Id = :req.Id];
        Group bugQueue = [SELECT Id FROM Group WHERE DeveloperName = 'Bug' LIMIT 1];
        System.assertEquals(bugQueue.Id, inserted.OwnerId, 'Bug requests should be auto-assigned to the Bug queue');
    }

    @isTest
    static void testCannotReopenClosedRequest() {
        Request__c req = new Request__c(Name = 'Closable Request', Request_Type__c = 'Bug', Status__c = 'Closed');
        insert req;

        req.Status__c = 'Open';

        Test.startTest();
        Database.SaveResult result = Database.update(req, false);
        Test.stopTest();

        System.assertEquals(false, result.isSuccess(), 'Reopening a closed request should be blocked');
    }

    @isTest
    static void testClosedDateStampedOnClosure() {
        Request__c req = new Request__c(Name = 'To Close', Request_Type__c = 'Bug');
        insert req;

        req.Status__c = 'Closed';

        Test.startTest();
        update req;
        Test.stopTest();

        Request__c closed = [SELECT Closed_Date__c FROM Request__c WHERE Id = :req.Id];
        System.assertNotEquals(null, closed.Closed_Date__c, 'Closed_Date__c should be stamped when status moves to Closed');
    }

    @isTest
    static void testBulkInsertTwoHundredRecords() {
        List<Request__c> requests = new List<Request__c>();
        for (Integer i = 0; i < 200; i++) {
            requests.add(new Request__c(Name = 'Bulk Request ' + i, Request_Type__c = 'Bug'));
        }

        Test.startTest();
        insert requests;
        Test.stopTest();

        List<Request__c> inserted = [SELECT Status__c FROM Request__c WHERE Id IN :requests];
        System.assertEquals(200, inserted.size());
        for (Request__c r : inserted) {
            System.assertEquals('Open', r.Status__c);
        }
    }
}
