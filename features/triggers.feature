# Copyright 2026 SwitchPost Authors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

@triggers
Feature: Trigger Management
  As an API consumer
  I want to manage triggers on tasks
  So that I can configure when tasks execute automatically

  Background:
    Given a SwitchPost client with valid credentials
    And a task exists with the following properties:
      | name | e2e-trigger-parent |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

  @smoke
  Scenario: Full CRON trigger CRUD lifecycle
    # Create
    When I create a trigger on the task with the following properties:
      | name     | e2e-cron-trigger    |
      | type     | cron                |
      | schedule | 0 */6 * * *         |
      | timezone | America/New_York    |
    Then the response status should be 201
    And the trigger should have a "trig_" prefixed ID
    And the trigger name should be "e2e-cron-trigger"
    And the trigger type should be "cron"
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
      | schedule | 0 0 * * *                |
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
      | type | http             |
    Then the response status should be 201
    And the trigger type should be "http"
    And the trigger enabled should be true

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Create an EVENT trigger with source task
    Given another task exists with the following properties:
      | name | e2e-trigger-source-task |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I create a trigger on the first task with the following properties:
      | name           | e2e-event-trigger  |
      | type           | event              |
      | source_task_id | <source_task_id>   |
      | on_status      | completed          |
      | forward_result | true               |
    Then the response status should be 201
    And the trigger type should be "event"
    And the trigger source_task_id should match the source task ID
    And the trigger on_status should be "completed"
    And the trigger forward_result should be true

    # Cleanup
    When I delete the trigger
    And I delete the source task

  Scenario: Create a CRON trigger with default payload
    When I create a trigger on the task with the following properties:
      | name            | e2e-cron-with-payload         |
      | type            | cron                          |
      | schedule        | 0 12 * * 1                    |
      | default_payload | {"report_type": "weekly"}     |
    Then the response status should be 201
    And the trigger default_payload should contain "report_type"

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Create a disabled trigger
    When I create a trigger on the task with the following properties:
      | name     | e2e-disabled-trigger |
      | type     | cron                 |
      | schedule | 0 0 * * *            |
      | enabled  | false                |
    Then the response status should be 201
    And the trigger enabled should be false

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Update trigger enabled state
    When I create a trigger on the task with the following properties:
      | name     | e2e-toggle-trigger |
      | type     | cron               |
      | schedule | 0 0 * * *          |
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

  Scenario: Create a CRON trigger with delay override
    When I create a trigger on the task with the following properties:
      | name          | e2e-cron-with-delay |
      | type          | cron                |
      | schedule      | 0 0 * * *           |
      | delay_seconds | 30                  |
    Then the response status should be 201
    And the trigger delay_seconds should be 30

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Create a trigger with idempotency key expression
    When I create a trigger on the task with the following properties:
      | name                 | e2e-trigger-idemp-key |
      | type                 | http                  |
      | idempotency_key_expr | data.order_id         |
    Then the response status should be 201
    And the trigger idempotency_key_expr should be "data.order_id"

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Create a HEARTBEAT trigger with interval
    When I create a trigger on the task with the following properties:
      | name                  | e2e-heartbeat-trigger |
      | type                  | heartbeat             |
      | heartbeat_interval_ms | 60000                 |
      | failure_threshold     | 3                     |
      | recovery_threshold    | 2                     |
    Then the response status should be 201
    And the trigger type should be "heartbeat"
    And the trigger heartbeat_interval_ms should be 60000
    And the trigger failure_threshold should be 3
    And the trigger recovery_threshold should be 2
    And the trigger should have a checkin_tokens array

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Create a HEARTBEAT trigger with cron schedule
    When I create a trigger on the task with the following properties:
      | name               | e2e-heartbeat-cron-trigger |
      | type               | heartbeat                  |
      | heartbeat_schedule | */5 * * * *                |
      | heartbeat_timezone | UTC                        |
      | checkin_margin_ms  | 30000                      |
      | max_runtime_ms     | 120000                     |
      | failure_threshold  | 2                          |
      | recovery_threshold | 1                          |
    Then the response status should be 201
    And the trigger type should be "heartbeat"
    And the trigger heartbeat_schedule should be "*/5 * * * *"
    And the trigger heartbeat_timezone should be "UTC"
    And the trigger checkin_margin_ms should be 30000
    And the trigger max_runtime_ms should be 120000

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: List triggers for a task with cursor pagination
    When I create a trigger on the task with the following properties:
      | name     | e2e-list-trigger-a |
      | type     | cron               |
      | schedule | 0 0 * * *          |
    And I create a trigger on the task with the following properties:
      | name | e2e-list-trigger-b |
      | type | http               |
    And I create a trigger on the task with the following properties:
      | name     | e2e-list-trigger-c |
      | type     | cron               |
      | schedule | 0 12 * * *         |

    When I list triggers for the task with limit 2
    Then the response status should be 200
    And the trigger list should have an "items" array
    And the trigger list should have a "has_more" boolean
    And the trigger list "items" should contain at most 2 triggers
    And if has_more is true then next_cursor should be present

    When I list triggers for the task using the next cursor
    Then the response status should be 200
    And the trigger list should have an "items" array
    And the trigger list "items" should contain at least 1 trigger

    # Cleanup
    When I delete all triggers with name prefix "e2e-list-trigger-"

  Scenario: List triggers for a task with no triggers returns empty list
    Given a task exists with the following properties:
      | name | e2e-trigger-empty-list |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I list triggers for the newly created task
    Then the response status should be 200
    And the trigger list "items" should be empty
    And the trigger list "has_more" should be false

    # Cleanup
    When I delete the newly created task

  Scenario: Create a QUEUE trigger
    When I create a trigger on the task with the following properties:
      | name | e2e-queue-trigger |
      | type | queue             |
    Then the response status should be 201
    And the trigger type should be "queue"
    And the trigger enabled should be true

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  Scenario: Update trigger default_payload and delay_seconds via PATCH
    When I create a trigger on the task with the following properties:
      | name     | e2e-patch-trigger |
      | type     | cron              |
      | schedule | 0 0 * * *         |
    Then the response status should be 201

    When I update the trigger with the following properties:
      | default_payload | {"env": "production"} |
      | delay_seconds   | 60                    |
    Then the response status should be 200
    And the trigger default_payload should contain "env"
    And the trigger delay_seconds should be 60

    # TODO: Nullable field clearing requires framework support for distinguishing
    # JSON null from absent fields in Go (huma double-pointer limitation).
    # When I update the trigger clearing the following fields:
    #   | delay_seconds | null |
    # Then the response status should be 200
    # And the trigger delay_seconds should be null

    # Cleanup
    When I delete the trigger
    Then the response status should be 204

  @cleanup
  Scenario: Cleanup parent task
    When I delete the parent task
    Then the response status should be 204
