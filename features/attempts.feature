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

@attempts
Feature: Attempt Management
  As an API consumer
  I want to view execution attempts for task runs
  So that I can debug and monitor individual execution attempts

  Background:
    Given a SwitchPost client with valid credentials
    And a task exists with the following properties:
      | name | e2e-attempt-parent |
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

  @smoke
  Scenario: List attempts for a completed run
    When I submit a run for the task
    And I wait for the run to reach a terminal status

    When I list attempts for the run
    Then the response status should be 200
    And the attempt list should have an "items" array
    And the attempt list should have a "has_more" boolean
    And the attempt list "items" should contain at least 1 attempt
    And the first attempt should have an "att_" prefixed ID
    And the first attempt run_id should match the run ID
    And the first attempt attempt_number should be 1
    And the first attempt should have a status
    And the first attempt should have a scheduled_at timestamp
    And the first attempt should have a created_at timestamp
    And the first attempt should have a created_by value

  Scenario: Get a specific attempt by ID
    When I submit a run for the task
    And I wait for the run to reach a terminal status
    And I list attempts for the run

    When I get the first attempt by its ID
    Then the response status should be 200
    And the attempt ID should match the first attempt
    And the attempt run_id should match the run ID
    And the attempt attempt_number should be 1

  Scenario: Completed attempt has response details
    When I submit a run for the task
    And I wait for the run to reach a terminal status
    And I list attempts for the run

    When I get the first attempt by its ID
    Then the response status should be 200
    And the attempt should have a started_at timestamp
    And the attempt should have a completed_at timestamp
    And the attempt executor_status_code should be present

  Scenario: List attempts with cursor pagination
    # Create a task that will fail and retry, generating multiple attempts
    Given a task exists with the following properties:
      | name | e2e-attempt-pagination |
    And the task has an executor:
      | type   | http                                           |
      | config | {"url": "https://httpbin.org/status/500"}      |
    And the task has a retry policy:
      | max_attempts     | 3   |
      | initial_delay_ms | 100 |
      | multiplier       | 1.0 |
      | max_delay_ms     | 1000 |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201

    When I submit a run for the pagination task
    And I wait for the run to reach a terminal status

    When I list attempts for the run with limit 1
    Then the response status should be 200
    And the attempt list "items" should contain at most 1 attempt
    And the attempt list "has_more" should be true
    And the attempt list should have a "next_cursor" value

    When I list attempts for the run using the next cursor
    Then the response status should be 200
    And the attempt list "items" should contain at least 1 attempt

    # Cleanup
    When I delete the pagination task

  Scenario: Failed attempt has error details
    Given a task exists with the following properties:
      | name | e2e-attempt-error-details |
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

    When I submit a run for the error details task
    And I wait for the run to reach a terminal status
    And I list attempts for the run

    When I get the first attempt by its ID
    Then the response status should be 200
    And the attempt status should be "failed"
    And the attempt executor_status_code should be present
    And the attempt executor_result should be present

    # Cleanup
    When I delete the error details task

  Scenario: Get attempt for non-existent run returns 404
    When I get attempt "att_nonexistent999999" for run "run_nonexistent999999"
    Then the response status should be 404

  @cleanup
  Scenario: Cleanup parent task
    When I delete the parent task
    Then the response status should be 204
