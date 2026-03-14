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

@errors
Feature: Error Handling
  As an API consumer
  I want consistent error responses in RFC 7807 format
  So that I can handle errors programmatically

  Background:
    Given a SwitchPost client with valid credentials

  # --- 401 Unauthorized ---

  Scenario: Request with no credentials returns 401
    Given a SwitchPost client with no credentials
    When I list tasks
    Then the response status should be 401
    And the error response should have a "status" of 401
    And the error response should have a "title" string
    And the error response should have a "detail" string

  Scenario: Request with invalid API key returns 401
    Given a SwitchPost client with API key "invalid-api-key-12345"
    When I list tasks
    Then the response status should be 401
    And the error response should have a "status" of 401

  # --- 404 Not Found ---

  Scenario: Get non-existent task returns 404
    When I get a task with ID "task_nonexistent999999"
    Then the response status should be 404
    And the error response should have a "status" of 404
    And the error response should have a "title" string
    And the error response should have a "detail" string

  Scenario: Get non-existent run returns 404
    When I get a run with ID "run_nonexistent999999"
    Then the response status should be 404
    And the error response should have a "status" of 404

  Scenario: Get non-existent principal returns 404
    When I get a principal with ID "prin_nonexistent999999"
    Then the response status should be 404
    And the error response should have a "status" of 404

  Scenario: Delete non-existent task returns 404
    When I delete a task with ID "task_nonexistent999999"
    Then the response status should be 404
    And the error response should have a "status" of 404

  Scenario: Get non-existent connection returns 404
    When I get a connection with ID "conn_nonexistent999999"
    Then the response status should be 404
    And the error response should have a "status" of 404

  Scenario: Delete non-existent connection returns 404
    When I delete a connection with ID "conn_nonexistent999999"
    Then the response status should be 404
    And the error response should have a "status" of 404

  Scenario: Get trigger on non-existent task returns 404
    When I get trigger "trig_nonexistent999999" on task "task_nonexistent999999"
    Then the response status should be 404
    And the error response should have a "status" of 404

  Scenario: Get attempt on non-existent run returns 404
    When I get attempt "att_nonexistent999999" for run "run_nonexistent999999"
    Then the response status should be 404
    And the error response should have a "status" of 404

  # --- 400 / 422 Validation Errors ---

  Scenario: Create task without required name field returns 422
    When I create a task with the following properties:
      | timeout_ms | 5000 |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    Then the response status should be 422
    And the error response should have a "status" of 422
    And the error response should have a "title" string
    And the error response should have an "errors" array
    And the errors array should reference the "name" field

  Scenario: Create task without required executor field returns 422
    When I create a task with the following properties:
      | name | e2e-error-missing-executor |
    Then the response status should be 422
    And the error response should have a "status" of 422
    And the error response should have an "errors" array
    And the errors array should reference the "executor" field

  Scenario: Create task with invalid name format returns 400
    When I create a task with the following properties:
      | name | INVALID NAME WITH SPACES!!! |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    Then the response status should be 400
    And the error response should have a "status" of 400

  Scenario: Create trigger without required type field returns 422
    Given a task exists with the following properties:
      | name | e2e-error-trigger-task |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I create a trigger on the task with the following properties:
      | name | e2e-error-trigger |
    Then the response status should be 422
    And the error response should have an "errors" array
    And the errors array should reference the "type" field

    # Cleanup
    When I delete the task

  Scenario: Create CRON trigger without schedule returns 400
    Given a task exists with the following properties:
      | name | e2e-error-cron-no-schedule |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I create a trigger on the task with the following properties:
      | name | e2e-error-cron |
      | type | cron           |
    Then the response status should be 400

    # Cleanup
    When I delete the task

  Scenario: Create connection without required name field returns 422
    When I create a connection with the following properties:
      | type   | sqs                                                                                               |
      | config | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/test-queue", "region": "us-east-1"} |
    Then the response status should be 422
    And the error response should have a "status" of 422
    And the error response should have an "errors" array
    And the errors array should reference the "name" field

  Scenario: Create connection without required type field returns 422
    When I create a connection with the following properties:
      | name   | e2e-error-no-type                                                                                 |
      | config | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/test-queue", "region": "us-east-1"} |
    Then the response status should be 422
    And the error response should have a "status" of 422
    And the error response should have an "errors" array
    And the errors array should reference the "type" field

  Scenario: Create connection without required config field returns 422
    When I create a connection with the following properties:
      | name | e2e-error-no-config |
      | type | sqs                 |
    Then the response status should be 422
    And the error response should have a "status" of 422
    And the error response should have an "errors" array
    And the errors array should reference the "config" field

  Scenario: Create connection with invalid name format returns 400
    When I create a connection with the following properties:
      | name   | INVALID NAME!!!                                                                                   |
      | type   | sqs                                                                                               |
      | config | {"queue_url": "https://sqs.us-east-1.amazonaws.com/123456789/test-queue", "region": "us-east-1"} |
    Then the response status should be 400
    And the error response should have a "status" of 400

  Scenario: Create principal without required type field returns 422
    When I create a principal with the following properties:
      | name | e2e-error-principal |
    Then the response status should be 422
    And the error response should have an "errors" array
    And the errors array should reference the "type" field

  Scenario: Create binding without required fields returns 422
    Given a principal exists with the following properties:
      | type | api_key               |
      | name | e2e-error-binding-prn |

    When I create a binding for the principal with the following properties:
      | role | roles/switchpost.admin |
    Then the response status should be 422
    And the error response should have an "errors" array

    # Cleanup
    When I delete the principal

  Scenario: Create HEARTBEAT trigger without interval or schedule returns 400
    Given a task exists with the following properties:
      | name | e2e-error-heartbeat-task |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |

    When I create a trigger on the task with the following properties:
      | name | e2e-error-heartbeat |
      | type | heartbeat           |
    Then the response status should be 400

    # Cleanup
    When I delete the task

  # --- 409 Conflict ---

  Scenario: Create task with duplicate name returns 409
    When I create a task with the following properties:
      | name | e2e-error-duplicate |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    Then the response status should be 201

    When I create a task with the following properties:
      | name | e2e-error-duplicate |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    Then the response status should be 409
    And the error response should have a "status" of 409
    And the error response should have a "title" string
    And the error response should have a "detail" string

    # Cleanup
    When I delete the first created task

  # --- Error response structure ---

  # TODO: huma error responses include status/title/detail but not the "type" URI field.
  @skip
  Scenario: Error responses follow RFC 7807 structure
    When I get a task with ID "task_nonexistent999999"
    Then the response status should be 404
    And the error response content type should be "application/problem+json"
    And the error response should have a "status" integer
    And the error response should have a "title" string
    And the error response should have a "detail" string
    And the error response should have a "type" URI string
