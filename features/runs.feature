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

@runs
Feature: Run Management
  As an API consumer
  I want to manage task runs
  So that I can execute tasks and monitor their progress

  Background:
    Given a SwitchPost client with valid credentials
    And a task exists with the following properties:
      | name | e2e-run-parent |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201

  @smoke
  Scenario: Submit and retrieve a run
    When I submit a run for the task with payload:
      | key     | value |
      | message | hello |
    Then the response status should be 202
    And the run should have a "run_" prefixed ID
    And the run status should be "pending"
    And the run task_id should match the task ID
    And the run max_attempts should be a positive integer
    And the run executor type should be "http"
    And the run priority should be a non-negative integer
    And the run should have created info with created_at and created_by

    When I get the run by its ID
    Then the response status should be 200
    And the run ID should match the submitted run

  Scenario: Submit a run without payload
    When I submit a run for the task
    Then the response status should be 202
    And the run should have a "run_" prefixed ID
    And the run status should be "pending"

  Scenario: Submit a run with delay
    When I submit a run for the task with:
      | payload       | {"delayed": true} |
      | delay_seconds | 120               |
    Then the response status should be 202
    And the run should have a "run_" prefixed ID
    And the run status should be "pending"
    And the run scheduled_at should be in the future

    # Cleanup - cancel the delayed run
    When I cancel the run

  Scenario: List runs with cursor pagination
    # Submit multiple runs
    When I submit a run for the task with payload:
      | key | value |
      | idx | 1     |
    And I submit a run for the task with payload:
      | key | value |
      | idx | 2     |
    And I submit a run for the task with payload:
      | key | value |
      | idx | 3     |

    When I list runs for the task with limit 2
    Then the response status should be 200
    And the run list should have an "items" array
    And the run list should have a "has_more" boolean
    And the run list "items" should contain at most 2 runs
    And if has_more is true then next_cursor should be present

    When I list runs for the task using the next cursor
    Then the response status should be 200
    And the run list should have an "items" array
    And the run list "items" should contain at least 1 run

  Scenario: List runs filtered by status
    When I submit a run for the task
    Then the response status should be 202

    When I list runs for the task with status "pending"
    Then the response status should be 200
    And every run in the list should have status "pending"

  Scenario: Cancel a pending run
    When I submit a run for the task
    Then the response status should be 202

    When I cancel the run
    Then the response status should be 200
    And the run status should be "cancelled"
    And the run cancelled_at should be present
    And the run cancelled_by should be present

  Scenario: Get run by ID with a non-existent ID
    When I get a run with ID "run_nonexistent999999"
    Then the response status should be 404

  Scenario: Cancel an already-cancelled run fails
    When I submit a run for the task
    Then the response status should be 202

    When I cancel the run
    Then the response status should be 200

    When I cancel the run again
    Then the response status should be 409

  Scenario: Retry a failed run
    # Note: This scenario requires the run to reach FAILED status.
    # In e2e tests, the task endpoint may need to be configured to fail,
    # or we rely on a timeout. The step implementation must wait for
    # the run to reach a terminal state before retrying.
    Given a task exists with the following properties:
      | name | e2e-run-retry-target |
    And the task has an executor:
      | type   | http                                           |
      | config | {"url": "https://httpbin.org/status/500"}      |
    And the task has a retry policy:
      | max_attempts     | 1   |
      | initial_delay_ms | 100 |
      | multiplier       | 1.0 |
      | max_delay_ms     | 1000 |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201

    When I submit a run for the retry task
    And I wait for the run to reach a terminal status
    Then the run status should be "failed"

    When I retry the run
    Then the response status should be 202
    And the run status should be "in_progress"

    # Cleanup
    When I delete the retry task

  Scenario: List runs with default pagination
    When I list runs for the task
    Then the response status should be 200
    And the run list should have an "items" array
    And the run list should have a "has_more" boolean

  Scenario: Get result metadata for a completed run
    Given a task exists with the following properties:
      | name           | e2e-run-result-target |
      | store_response | true                  |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And the task has a retry policy:
      | max_attempts     | 1   |
      | initial_delay_ms | 100 |
      | multiplier       | 1.0 |
      | max_delay_ms     | 1000 |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201

    When I submit a run for the result task with payload:
      | key     | value  |
      | message | result |
    And I wait for the run to reach a terminal status
    Then the run status should be "completed"

    When I get the result for the run
    Then the response status should be 200
    And the result should have an "id" string
    And the result attempt_id should have an "att_" prefix
    And the result run_id should match the run ID
    And the result status_code should be a valid HTTP status code
    And the result blob_url should be a URL string
    And the result stored_at should be a timestamp
    And the result content_type should be a string
    And the result content_length should be a positive integer
    And the result expires_at should be a timestamp or null

    # Cleanup
    When I delete the result task

  Scenario: Stream result blob for a completed run
    Given a task exists with the following properties:
      | name           | e2e-run-result-blob |
      | store_response | true                |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And the task has a retry policy:
      | max_attempts     | 1   |
      | initial_delay_ms | 100 |
      | multiplier       | 1.0 |
      | max_delay_ms     | 1000 |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201

    When I submit a run for the blob task with payload:
      | key     | value |
      | message | blob  |
    And I wait for the run to reach a terminal status
    Then the run status should be "completed"

    When I get the result blob for the run
    Then the response status should be 200
    And the response should have a Content-Type header
    And the response should have an ETag header
    And the response body should not be empty
    And the response should have a Cache-Control header
    And the response should support conditional requests via If-None-Match

    When I get the result blob for the run with If-None-Match set to the ETag
    Then the response status should be 304

    # Cleanup
    When I delete the blob task

  @cleanup
  Scenario: Cleanup parent task
    When I delete the parent task
    Then the response status should be 204
