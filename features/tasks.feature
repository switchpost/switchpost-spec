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

@tasks
Feature: Task Management
  As an API consumer
  I want to manage tasks
  So that I can configure execution backends for scheduled runs

  Background:
    Given a SwitchPost client with valid credentials

  @smoke
  Scenario: Full task CRUD lifecycle
    # Create
    When I create a task with the following properties:
      | name       | e2e-task-crud |
      | timeout_ms | 5000          |
    And the task has an executor:
      | type | http                                          |
      | config | {"url": "https://httpbin.org/post"}        |
    Then the response status should be 201
    And the task should have a "task_" prefixed ID
    And the task name should be "e2e-task-crud"
    And the task executor type should be "http"
    And the task executor config url should be "https://httpbin.org/post"
    And the task timeout_ms should be 5000
    And the task should have audit timestamps

    # Read
    When I get the task by its ID
    Then the response status should be 200
    And the task name should be "e2e-task-crud"

    # Update
    When I update the task with the following properties:
      | timeout_ms | 10000 |
    And the task update has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/put"}        |
    Then the response status should be 200
    And the task executor config url should be "https://httpbin.org/put"
    And the task timeout_ms should be 10000
    And the task name should be "e2e-task-crud"

    # Delete
    When I delete the task
    Then the response status should be 204

    # Verify deletion
    When I get the task by its ID
    Then the response status should be 404

  Scenario: Create a task with all optional fields
    When I create a task with the following properties:
      | name                        | e2e-task-full-options |
      | timeout_ms                  | 15000                 |
      | max_concurrency             | 5                     |
      | store_response              | true                  |
      | result_ttl_seconds          | 3600                  |
      | default_delay_seconds       | 10                    |
      | concurrency_overflow_policy | reject                |
      | idempotency_policy          | reject                |
      | idempotency_cooldown_seconds | 300                  |
    And the task has an executor:
      | type   | http                                                                           |
      | config | {"url": "https://httpbin.org/post", "success_codes": [200, 201, 202], "permanent_failure_codes": [400, 422]} |
    Then the response status should be 201
    And the task max_concurrency should be 5
    And the task store_response should be true
    And the task result_ttl_seconds should be 3600
    And the task default_delay_seconds should be 10
    And the task concurrency_overflow_policy should be "reject"
    And the task idempotency_policy should be "reject"
    And the task idempotency_cooldown_seconds should be 300
    And the task executor config success_codes should contain 200
    And the task executor config permanent_failure_codes should contain 400

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: Create a task with retry policy
    When I create a task with the following properties:
      | name | e2e-task-retry |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And the task has a retry policy:
      | max_attempts     | 5     |
      | initial_delay_ms | 1000  |
      | multiplier       | 2.0   |
      | max_delay_ms     | 30000 |
    Then the response status should be 201
    And the task retry_policy max_attempts should be 5
    And the task retry_policy initial_delay_ms should be 1000
    And the task retry_policy multiplier should be 2.0
    And the task retry_policy max_delay_ms should be 30000

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: Create a task with rate limit
    When I create a task with the following properties:
      | name | e2e-task-rate-limit |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And the task has a rate limit:
      | max_per_second | 10 |
    Then the response status should be 201
    And the task rate_limit max_per_second should be 10

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: Update only specific task fields (partial update)
    When I create a task with the following properties:
      | name       | e2e-task-partial-update |
      | timeout_ms | 5000                    |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    Then the response status should be 201

    When I update the task with the following properties:
      | timeout_ms | 20000 |
    Then the response status should be 200
    And the task timeout_ms should be 20000
    And the task executor config url should be "https://httpbin.org/post"
    And the task name should be "e2e-task-partial-update"

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: List tasks returns offset-paginated results
    # Create multiple tasks
    When I create a task with the following properties:
      | name | e2e-task-list-a |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And I create a task with the following properties:
      | name | e2e-task-list-b |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And I create a task with the following properties:
      | name | e2e-task-list-c |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I list tasks with limit 2 and offset 0
    Then the response status should be 200
    And the task list should have an "items" array
    And the task list should have a "total" count of at least 3
    And the task list "limit" should be 2
    And the task list "offset" should be 0
    And the task list "items" should contain at most 2 tasks

    When I list tasks with limit 2 and offset 2
    Then the response status should be 200
    And the task list "offset" should be 2
    And the task list "items" should contain at least 1 task

    # Cleanup
    When I delete all tasks with name prefix "e2e-task-list-"

  Scenario: List tasks with default pagination
    When I list tasks
    Then the response status should be 200
    And the task list should have an "items" array
    And the task list should have a "total" count
    And the task list should have an "offset" value
    And the task list should have a "limit" value

  Scenario: Submit a run from a task
    When I create a task with the following properties:
      | name | e2e-task-submit-run |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201

    When I submit a run for the task with payload:
      | key   | value |
      | hello | world |
    Then the response status should be 202
    And the run should have a "run_" prefixed ID
    And the run status should be "pending"
    And the run task_id should match the task ID

    # Cleanup - cancel the run, then delete the task
    When I cancel the run
    When I delete the task
    Then the response status should be 204

  Scenario: Submit a run with a webhook URL
    When I create a task with the following properties:
      | name | e2e-task-run-webhook |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201

    When I submit a run for the task with:
      | payload     | {"notify": true}        |
      | webhook_url | https://httpbin.org/post |
    Then the response status should be 202
    And the run should have a "run_" prefixed ID

    # Cleanup - cancel the run, then delete the task
    When I cancel the run
    When I delete the task
    Then the response status should be 204

  Scenario: Submit a run with a delay
    When I create a task with the following properties:
      | name | e2e-task-run-delay |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201

    When I submit a run for the task with:
      | payload       | {"delayed": true} |
      | delay_seconds | 60                |
    Then the response status should be 202
    And the run should have a "run_" prefixed ID
    And the run scheduled_at should be in the future

    # Cleanup - cancel the delayed run, then delete the task
    When I cancel the run
    When I delete the task
    Then the response status should be 204

  Scenario: Create a task with duplicate name fails
    When I create a task with the following properties:
      | name | e2e-task-duplicate |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    Then the response status should be 201

    When I create a task with the following properties:
      | name | e2e-task-duplicate |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    Then the response status should be 409

    # Cleanup
    When I delete the first created task

  Scenario: Update task retry policy via PATCH
    When I create a task with the following properties:
      | name | e2e-task-patch-retry |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And the task has a retry policy:
      | max_attempts     | 3    |
      | initial_delay_ms | 1000 |
      | multiplier       | 2.0  |
      | max_delay_ms     | 30000 |
    Then the response status should be 201

    When I update the task with the following properties:
      | retry_policy | {"max_attempts": 5, "initial_delay_ms": 2000, "multiplier": 3.0, "max_delay_ms": 60000} |
    Then the response status should be 200
    And the task retry_policy max_attempts should be 5
    And the task retry_policy initial_delay_ms should be 2000
    And the task retry_policy multiplier should be 3.0
    And the task retry_policy max_delay_ms should be 60000

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: Update task store_response and result_ttl_seconds via PATCH
    When I create a task with the following properties:
      | name           | e2e-task-patch-store |
      | store_response | true                 |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    Then the response status should be 201

    When I update the task with the following properties:
      | store_response     | false |
      | result_ttl_seconds | 7200  |
    Then the response status should be 200
    And the task store_response should be false
    And the task result_ttl_seconds should be 7200

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: Update task concurrency and idempotency policies via PATCH
    When I create a task with the following properties:
      | name | e2e-task-patch-policies |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    Then the response status should be 201

    When I update the task with the following properties:
      | default_delay_seconds        | 30     |
      | concurrency_overflow_policy  | reject |
      | idempotency_policy           | queue  |
      | idempotency_cooldown_seconds | 120    |
    Then the response status should be 200
    And the task default_delay_seconds should be 30
    And the task concurrency_overflow_policy should be "reject"
    And the task idempotency_policy should be "queue"
    And the task idempotency_cooldown_seconds should be 120

    # Cleanup
    When I delete the task
    Then the response status should be 204

  # TODO: Nullable field clearing requires framework support for distinguishing
  # JSON null from absent fields in Go (huma double-pointer limitation).
  @skip
  Scenario: Clear nullable task fields via update
    When I create a task with the following properties:
      | name            | e2e-task-clear-fields |
      | max_concurrency | 5                     |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And the task has a rate limit:
      | max_per_second | 10 |
    Then the response status should be 201
    And the task max_concurrency should be 5
    And the task rate_limit max_per_second should be 10

    When I update the task clearing the following fields:
      | max_concurrency | null |
      | rate_limit      | null |
    Then the response status should be 200
    And the task max_concurrency should be null
    And the task rate_limit should be null

    # Cleanup
    When I delete the task
    Then the response status should be 204
