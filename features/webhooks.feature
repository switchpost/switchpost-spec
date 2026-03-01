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

@webhooks
Feature: Webhook Management
  As an API consumer
  I want to register webhooks on task runs
  So that I can receive notifications when runs complete

  Background:
    Given a SwitchPost client with valid credentials
    And a task exists with the following properties:
      | name | e2e-webhook-parent |
    And the task has an executor:
      | type   | http                                      |
      | config | {"url": "https://httpbin.org/post"}       |
    And I create a trigger on the task with the following properties:
      | name    | default-http |
      | type    | http         |
      | enabled | true         |
    Then the response status should be 201
    And a run has been submitted for the task

  @smoke
  Scenario: Create, list, and delete a webhook
    # Create
    When I create a webhook on the run with the following properties:
      | url | https://httpbin.org/post |
    Then the response status should be 201
    And the webhook should have a "wh_" prefixed ID
    And the webhook url should be "https://httpbin.org/post"
    And the webhook run_id should match the run ID
    And the webhook should have created info with created_at and created_by

    # List
    When I list webhooks for the run
    Then the response status should be 200
    And the webhook list should have an "items" array
    And the webhook list "items" should contain at least 1 webhook
    And the webhook list should contain the created webhook

    # Delete
    When I delete the webhook
    Then the response status should be 204

    # Verify deletion
    When I list webhooks for the run
    Then the response status should be 200
    And the webhook list "items" should not contain the deleted webhook

  Scenario: Create a webhook with HMAC secret
    When I create a webhook on the run with the following properties:
      | url    | https://httpbin.org/post |
      | secret | my-signing-secret-12345 |
    Then the response status should be 201
    And the webhook should have a "wh_" prefixed ID
    And the webhook url should be "https://httpbin.org/post"

    # Cleanup
    When I delete the webhook
    Then the response status should be 204

  Scenario: Create multiple webhooks on the same run
    When I create a webhook on the run with the following properties:
      | url | https://httpbin.org/post?cb=1 |
    And I create a webhook on the run with the following properties:
      | url | https://httpbin.org/post?cb=2 |

    When I list webhooks for the run
    Then the response status should be 200
    And the webhook list "items" should contain at least 2 webhooks

    # Cleanup
    When I delete all webhooks for the run

  Scenario: List webhooks for a run with no webhooks returns empty list
    Given another run has been submitted for the task

    When I list webhooks for the new run
    Then the response status should be 200
    And the webhook list "items" should be empty

  Scenario: Delete a non-existent webhook returns 404
    When I delete a webhook with ID "wh_nonexistent999999" on the run
    Then the response status should be 404

  Scenario: Create a webhook with HTTP (non-HTTPS) URL fails
    When I create a webhook on the run with the following properties:
      | url | http://httpbin.org/post |
    Then the response status should be 400
    And the error response should have a "detail" string

  Scenario: Create a webhook with loopback URL fails
    When I create a webhook on the run with the following properties:
      | url | https://127.0.0.1/callback |
    Then the response status should be 400
    And the error response should have a "detail" string

  Scenario: Create a webhook with localhost URL fails
    When I create a webhook on the run with the following properties:
      | url | https://localhost/callback |
    Then the response status should be 400
    And the error response should have a "detail" string

  @cleanup
  Scenario: Cleanup parent task
    When I delete the parent task
    Then the response status should be 204
