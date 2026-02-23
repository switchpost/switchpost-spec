@triggers
Feature: Trigger Management
  As an API consumer
  I want to manage triggers on tasks
  So that I can configure when tasks execute automatically

  Background:
    Given a SwitchPost client with valid credentials
    And a task exists with the following properties:
      | name         | e2e-trigger-parent             |
      | endpoint_url | https://httpbin.org/post        |

  @smoke
  Scenario: Full CRON trigger CRUD lifecycle
    # Create
    When I create a trigger on the task with the following properties:
      | name     | e2e-cron-trigger               |
      | type     | CRON                           |
      | schedule | 0 */6 * * *                    |
      | timezone | America/New_York               |
    Then the response status should be 201
    And the trigger should have a "trg_" prefixed ID
    And the trigger name should be "e2e-cron-trigger"
    And the trigger type should be "CRON"
    And the trigger schedule should be "0 */6 * * *"
    And the trigger timezone should be "America/New_York"
    And the trigger enabled should be true
    And the trigger task_id should match the parent task ID
    And the trigger should have audit timestamps

    # Read
    When I get the trigger by its ID
    Then the response status should be 200
    And the trigger name should be "e2e-cron-trigger"

    # Update
    When I update the trigger with the following properties:
      | schedule | 0 0 * * * |
      | name     | e2e-cron-trigger-updated |
    Then the response status should be 200
    And the trigger schedule should be "0 0 * * *"
    And the trigger name should be "e2e-cron-trigger-updated"

    # Delete
    When I delete the trigger
    Then the response status should be 204

    # Verify deletion
    When I get the trigger by its ID
    Then the response status should be 404

  Scenario: Create an HTTP trigger
    When I create a trigger on the task with the following properties:
      | name | e2e-http-trigger |
      | type | HTTP             |
    Then the response status should be 201
    And the trigger type should be "HTTP"
    And the trigger enabled should be true

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Create an EVENT trigger with source task
    Given another task exists with the following properties:
      | name         | e2e-trigger-source-task        |
      | endpoint_url | https://httpbin.org/post        |

    When I create a trigger on the first task with the following properties:
      | name           | e2e-event-trigger              |
      | type           | EVENT                          |
      | source_task_id | <source_task_id>               |
      | on_status      | COMPLETED                      |
      | forward_result | true                           |
    Then the response status should be 201
    And the trigger type should be "EVENT"
    And the trigger source_task_id should match the source task ID
    And the trigger on_status should be "COMPLETED"
    And the trigger forward_result should be true

    # Cleanup
    When I delete the trigger
    And I delete the source task

  Scenario: Create a CRON trigger with default payload
    When I create a trigger on the task with the following properties:
      | name            | e2e-cron-with-payload          |
      | type            | CRON                           |
      | schedule        | 0 12 * * 1                     |
      | default_payload | {"report_type": "weekly"}      |
    Then the response status should be 201
    And the trigger default_payload should contain "report_type"

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Create a disabled trigger
    When I create a trigger on the task with the following properties:
      | name    | e2e-disabled-trigger |
      | type    | CRON                 |
      | schedule | 0 0 * * *           |
      | enabled | false                |
    Then the response status should be 201
    And the trigger enabled should be false

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Update trigger enabled state
    When I create a trigger on the task with the following properties:
      | name     | e2e-toggle-trigger             |
      | type     | CRON                           |
      | schedule | 0 0 * * *                      |
    Then the response status should be 201
    And the trigger enabled should be true

    When I update the trigger with the following properties:
      | enabled | false |
    Then the response status should be 200
    And the trigger enabled should be false

    When I update the trigger with the following properties:
      | enabled | true |
    Then the response status should be 200
    And the trigger enabled should be true

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: List triggers for a task
    When I create a trigger on the task with the following properties:
      | name     | e2e-list-trigger-a             |
      | type     | CRON                           |
      | schedule | 0 0 * * *                      |
    And I create a trigger on the task with the following properties:
      | name     | e2e-list-trigger-b             |
      | type     | HTTP                           |

    When I list triggers for the task
    Then the response status should be 200
    And the trigger list should have an "items" array
    And the trigger list "items" should contain at least 2 triggers

    # Cleanup
    When I delete all triggers with name prefix "e2e-list-trigger-"

  Scenario: List triggers for a task with no triggers returns empty list
    Given a task exists with the following properties:
      | name         | e2e-trigger-empty-list         |
      | endpoint_url | https://httpbin.org/post        |

    When I list triggers for the newly created task
    Then the response status should be 200
    And the trigger list "items" should be empty

    # Cleanup
    When I delete the newly created task

  @cleanup
  Scenario: Cleanup parent task
    When I delete the parent task
    Then the response status should be 204
