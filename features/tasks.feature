@tasks
Feature: Task Management
  As an API consumer
  I want to manage tasks
  So that I can configure endpoints for scheduled execution

  Background:
    Given a SwitchPost client with valid credentials

  @smoke
  Scenario: Full task CRUD lifecycle
    # Create
    When I create a task with the following properties:
      | name         | e2e-task-crud                        |
      | endpoint_url | https://httpbin.org/post              |
      | timeout_ms   | 5000                                 |
    Then the response status should be 201
    And the task should have a "tsk_" prefixed ID
    And the task name should be "e2e-task-crud"
    And the task endpoint_url should be "https://httpbin.org/post"
    And the task timeout_ms should be 5000
    And the task should have audit timestamps

    # Read
    When I get the task by its ID
    Then the response status should be 200
    And the task name should be "e2e-task-crud"

    # Update
    When I update the task with the following properties:
      | endpoint_url | https://httpbin.org/put |
      | timeout_ms   | 10000                  |
    Then the response status should be 200
    And the task endpoint_url should be "https://httpbin.org/put"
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
      | name                  | e2e-task-full-options         |
      | endpoint_url          | https://httpbin.org/post       |
      | timeout_ms            | 15000                         |
      | max_concurrency       | 5                             |
      | store_response        | true                          |
      | result_ttl_seconds    | 3600                          |
      | success_codes         | [200, 201, 202]               |
      | permanent_failure_codes | [400, 422]                  |
    Then the response status should be 201
    And the task max_concurrency should be 5
    And the task store_response should be true
    And the task result_ttl_seconds should be 3600
    And the task success_codes should contain 200
    And the task permanent_failure_codes should contain 400

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: Create a task with retry policy
    When I create a task with the following properties:
      | name         | e2e-task-retry                 |
      | endpoint_url | https://httpbin.org/post        |
    And the task has a retry policy:
      | max_attempts     | 5    |
      | initial_delay_ms | 1000 |
      | multiplier       | 2.0  |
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
      | name         | e2e-task-rate-limit            |
      | endpoint_url | https://httpbin.org/post        |
    And the task has a rate limit:
      | max_per_second | 10 |
    Then the response status should be 201
    And the task rate_limit max_per_second should be 10

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: Update only specific task fields (partial update)
    When I create a task with the following properties:
      | name         | e2e-task-partial-update        |
      | endpoint_url | https://httpbin.org/post        |
      | timeout_ms   | 5000                           |
    Then the response status should be 201

    When I update the task with the following properties:
      | timeout_ms | 20000 |
    Then the response status should be 200
    And the task timeout_ms should be 20000
    And the task endpoint_url should be "https://httpbin.org/post"
    And the task name should be "e2e-task-partial-update"

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: List tasks returns offset-paginated results
    # Create multiple tasks
    When I create a task with the following properties:
      | name         | e2e-task-list-a                |
      | endpoint_url | https://httpbin.org/post        |
    And I create a task with the following properties:
      | name         | e2e-task-list-b                |
      | endpoint_url | https://httpbin.org/post        |
    And I create a task with the following properties:
      | name         | e2e-task-list-c                |
      | endpoint_url | https://httpbin.org/post        |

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
      | name         | e2e-task-submit-run            |
      | endpoint_url | https://httpbin.org/post        |
    Then the response status should be 201

    When I submit a run for the task with payload:
      | key   | value |
      | hello | world |
    Then the response status should be 202
    And the run should have a "run_" prefixed ID
    And the run status should be "PENDING"
    And the run task_id should match the task ID

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: Submit a run with a webhook URL
    When I create a task with the following properties:
      | name         | e2e-task-run-webhook           |
      | endpoint_url | https://httpbin.org/post        |
    Then the response status should be 201

    When I submit a run for the task with:
      | payload     | {"notify": true}               |
      | webhook_url | https://httpbin.org/post        |
    Then the response status should be 202
    And the run should have a "run_" prefixed ID

    # Cleanup
    When I delete the task
    Then the response status should be 204

  Scenario: Create a task with duplicate name fails
    When I create a task with the following properties:
      | name         | e2e-task-duplicate             |
      | endpoint_url | https://httpbin.org/post        |
    Then the response status should be 201

    When I create a task with the following properties:
      | name         | e2e-task-duplicate             |
      | endpoint_url | https://httpbin.org/post        |
    Then the response status should be 409

    # Cleanup
    When I delete the first created task
